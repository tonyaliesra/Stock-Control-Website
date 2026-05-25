using Dapper;
using StockApi.Data;

namespace StockApi.Repositories;

public class CategoryRepository
{
    private readonly Db _db;
    public CategoryRepository(Db db) => _db = db;

    // /api/categories/summary
    public async Task<int> GetTotalProductCountAsync()
    {
        using var conn = _db.CreateConnection();
        // İstersen Products tablosundan say:
        // return await conn.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM dbo.Products");
        // Senin eski mantık (sales_profit'ten):
        return await conn.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM dbo.Products");
    }

    // /api/categories
    public async Task<IEnumerable<CategoryRow>> GetCategoriesAsync()
    {
        using var conn = _db.CreateConnection();

        const string sql = @"
WITH SubStats AS (
    SELECT
        CategoryID,
        COUNT(DISTINCT ProductSubCategory) AS SubCategoryCount
    FROM dbo.sales_profit
    WHERE ProductSubCategory IS NOT NULL
    GROUP BY CategoryID
),
ProductStats AS (
    SELECT
        CategoryID,
        COUNT(*) AS ProductCount
    FROM dbo.Products
    GROUP BY CategoryID
)
SELECT
    c.CategoryID,
    c.Name AS CategoryName,
    ISNULL(ss.SubCategoryCount, 0) AS SubCategoryCount,
    ISNULL(ps.ProductCount, 0) AS ProductCount,
    c.SubCategoryName
FROM dbo.Categories c
LEFT JOIN SubStats ss ON ss.CategoryID = c.CategoryID
LEFT JOIN ProductStats ps ON ps.CategoryID = c.CategoryID
ORDER BY c.Name;
";
        return await conn.QueryAsync<CategoryRow>(sql);
    }

    public async Task<int> CreateAsync(CategoryCreateDto dto)
    {
        using var conn = _db.CreateConnection();

const string insertSql = @"
INSERT INTO dbo.Categories (Name, ImageUrl, SubCategoryName)
VALUES (@CategoryName, @ImageUrl, @SubCategoryName);
SELECT CAST(SCOPE_IDENTITY() AS INT);

";
        var id = await conn.ExecuteScalarAsync<int>(insertSql, dto);

        // Eski davranış: satışlarda CategoryID boşsa doldur
        const string updateSalesSql = @"
UPDATE s
SET s.CategoryID = @CategoryID
FROM dbo.sales_profit s
WHERE s.ProductCategory = @CategoryName AND s.CategoryID IS NULL;
";
        await conn.ExecuteAsync(updateSalesSql, new { CategoryID = id, dto.CategoryName });

        return id;
    }

    public async Task<int> UpdateAsync(int id, CategoryUpdateDto dto)
    {
        using var conn = _db.CreateConnection();

const string updateCategorySql = @"
UPDATE dbo.Categories
SET Name = @CategoryName,
    ImageUrl = @ImageUrl,
    SubCategoryName = @SubCategoryName
WHERE CategoryID = @Id;
";
        var affected = await conn.ExecuteAsync(updateCategorySql, new
{
    Id = id,
    dto.CategoryName,
    dto.ImageUrl,
    dto.SubCategoryName
});if (affected == 0) return 0;

        const string updateSalesSql = @"
UPDATE s
SET s.ProductCategory = @CategoryName
FROM dbo.sales_profit s
WHERE s.CategoryID = @Id;
";
        await conn.ExecuteAsync(updateSalesSql, new { Id = id, dto.CategoryName });

        return affected;
    }

    public async Task<(bool ok, string? error, int affected)> DeleteAsync(int id)
    {
        using var conn = _db.CreateConnection();

        const string checkSql = @"SELECT COUNT(*) FROM dbo.sales_profit WHERE CategoryID = @Id;";
        var usageCount = await conn.ExecuteScalarAsync<int>(checkSql, new { Id = id });
        if (usageCount > 0)
            return (false, "Bu kategori satışlarda kullanıldığı için silinemez.", 0);

        const string deleteSql = @"DELETE FROM dbo.Categories WHERE CategoryID = @Id;";
        var affected = await conn.ExecuteAsync(deleteSql, new { Id = id });
        return (true, null, affected);
    }

    public async Task<IEnumerable<string>> GetSubCategoriesAsync(int categoryId)
    {
        using var conn = _db.CreateConnection();

        const string sql = @"
SELECT DISTINCT ProductSubCategory
FROM dbo.sales_profit
WHERE CategoryID = @CategoryID AND ProductSubCategory IS NOT NULL
ORDER BY ProductSubCategory;
";
        return await conn.QueryAsync<string>(sql, new { CategoryID = categoryId });
    }


public async Task<IEnumerable<CategoryProductRow>> GetProductsByCategoryAsync(int categoryId)
{
    using var conn = _db.CreateConnection();

    const string sql = @"
SELECT
    ProductID,
    Name,
    ProductCode,
    StockQty,
    CriticalStock,
    SalesPrice,
    CostPrice
FROM dbo.Products
WHERE CategoryID = @CategoryID
ORDER BY Name;
";

    return await conn.QueryAsync<CategoryProductRow>(sql, new { CategoryID = categoryId });
}
}
// DTO/Row
public record CategoryRow(
    int CategoryID,
    string CategoryName,
    int SubCategoryCount,
    int ProductCount,
    string? SubCategoryName
);

public record CategoryCreateDto(
    string CategoryName,
    string? ImageUrl,
    string? SubCategoryName
);

public record CategoryUpdateDto(
    string CategoryName,
    string? ImageUrl,
    string? SubCategoryName
);

public record CategoryProductRow(
    int ProductID,
    string Name,
    string? ProductCode,
    decimal StockQty,
    decimal CriticalStock,
    decimal SalesPrice,
    decimal CostPrice
);
