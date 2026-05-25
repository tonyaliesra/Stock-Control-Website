using Dapper;
using StockApi.Data;
using StockApi.Dtos;

namespace StockApi.Repositories;

public class ProductRepository
{
    private readonly Db _db;
    public ProductRepository(Db db) => _db = db;

    public async Task<IEnumerable<ProductRow>> GetProductsAsync(string? search, int? categoryId, string? sort)
    {
        using var conn = _db.CreateConnection();

        var sql = @"
SELECT
    p.ProductID,
    p.CategoryID,
    c.Name AS CategoryName,
    p.Name,
    p.ProductCode,
    p.Unit,
    p.CostPrice,
    p.SalesPrice,
    p.Barcode,
    p.CriticalStock,
    p.Description,
    ISNULL((
    SELECT SUM(ws2.StockQty)
    FROM dbo.WarehouseStocks ws2
    WHERE ws2.ProductID = p.ProductID
), 0) AS StockQty,
    p.CreatedAt
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE 1=1
";
        var param = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql += @" AND (p.Name LIKE @Search OR p.ProductCode LIKE @Search OR p.Barcode LIKE @Search)";
            param.Add("@Search", "%" + search + "%");
        }

        if (categoryId.HasValue && categoryId.Value > 0)
        {
            sql += " AND p.CategoryID = @CategoryID";
            param.Add("@CategoryID", categoryId.Value);
        }

sql += sort switch
{
    "name_desc" => " ORDER BY p.Name DESC",
    "stock_asc" => @"
        ORDER BY ISNULL((
            SELECT SUM(ws2.StockQty)
            FROM dbo.WarehouseStocks ws2
            WHERE ws2.ProductID = p.ProductID
        ), 0) ASC, p.Name ASC",
    "stock_desc" => @"
        ORDER BY ISNULL((
            SELECT SUM(ws2.StockQty)
            FROM dbo.WarehouseStocks ws2
            WHERE ws2.ProductID = p.ProductID
        ), 0) DESC, p.Name ASC",
    _ => " ORDER BY p.Name ASC"
};

        var products = (await conn.QueryAsync<ProductBaseRow>(sql, param)).ToList();

        if (!products.Any())
            return Enumerable.Empty<ProductRow>();

        var productIds = products.Select(x => x.ProductID).ToArray();

const string warehouseSql = @"
SELECT
    ws.ProductID,
    w.WarehouseID,
    w.WarehouseName,
    SUM(ws.StockQty) AS StockQty
FROM dbo.WarehouseStocks ws
INNER JOIN dbo.Warehouses w ON w.WarehouseID = ws.WarehouseID
WHERE ws.ProductID IN @ProductIds
GROUP BY ws.ProductID, w.WarehouseID, w.WarehouseName
ORDER BY w.WarehouseName;
";

        var warehouseRows = await conn.QueryAsync<ProductWarehouseFlatRow>(
            warehouseSql,
            new { ProductIds = productIds }
        );

        var warehouseMap = warehouseRows
            .GroupBy(x => x.ProductID)
            .ToDictionary(
                g => g.Key,
                g => g.Select(x => new ProductWarehouseRow(
                    x.WarehouseID,
                    x.WarehouseName,
                    x.StockQty
                )).ToList()
            );

        return products.Select(p => new ProductRow(
            p.ProductID,
            p.CategoryID,
            p.CategoryName,
            p.Name,
            p.ProductCode,
            p.Unit,
            p.CostPrice,
            p.SalesPrice,
            p.Barcode,
            p.CriticalStock,
            p.Description,
            p.StockQty,
            p.CreatedAt,
            warehouseMap.TryGetValue(p.ProductID, out var whs)
                ? whs
                : new List<ProductWarehouseRow>()
        ));
    }
public async Task<ProductRow?> GetProductByIdAsync(int id)
{
    using var conn = _db.CreateConnection();

    const string productSql = @"
SELECT
    p.ProductID,
    p.CategoryID,
    c.Name AS CategoryName,
    p.Name,
    p.ProductCode,
    p.Unit,
    p.CostPrice,
    p.SalesPrice,
    p.Barcode,
    p.CriticalStock,
    p.Description,
    ISNULL((
    SELECT SUM(ws2.StockQty)
    FROM dbo.WarehouseStocks ws2
    WHERE ws2.ProductID = p.ProductID
), 0) AS StockQty,
    p.CreatedAt
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE p.ProductID = @Id;
";

    var product = await conn.QueryFirstOrDefaultAsync<ProductBaseRow>(
        productSql,
        new { Id = id }
    );

    if (product == null)
        return null;

const string warehouseSql = @"
SELECT
    ws.ProductID,
    w.WarehouseID,
    w.WarehouseName,
    SUM(ws.StockQty) AS StockQty
FROM dbo.WarehouseStocks ws
INNER JOIN dbo.Warehouses w ON w.WarehouseID = ws.WarehouseID
WHERE ws.ProductID = @Id
GROUP BY ws.ProductID, w.WarehouseID, w.WarehouseName
ORDER BY w.WarehouseName;
";

    var warehouses = (await conn.QueryAsync<ProductWarehouseFlatRow>(
        warehouseSql,
        new { Id = id }
    )).Select(x => new ProductWarehouseRow(
        x.WarehouseID,
        x.WarehouseName,
        x.StockQty
    )).ToList();

    return new ProductRow(
        product.ProductID,
        product.CategoryID,
        product.CategoryName,
        product.Name,
        product.ProductCode,
        product.Unit,
        product.CostPrice,
        product.SalesPrice,
        product.Barcode,
        product.CriticalStock,
        product.Description,
        product.StockQty,
        product.CreatedAt,
        warehouses
    );
}
    public async Task<int> CreateAsync(ProductCreateDto dto)
    {
        using var conn = _db.CreateConnection();
        conn.Open();

        using var tran = conn.BeginTransaction();

        try
        {
            var totalStock = dto.Warehouses?.Sum(x => x.StockQty) ?? 0;

            const string productSql = @"
INSERT INTO dbo.Products
(CategoryID, Name, ProductCode, Unit, CostPrice, SalesPrice, Barcode, CriticalStock, Description, StockQty)
VALUES
(@CategoryID, @Name, @ProductCode, @Unit, @CostPrice, @SalesPrice, @Barcode, @CriticalStock, @Description, @StockQty);
SELECT CAST(SCOPE_IDENTITY() AS INT);
";

            var productId = await conn.ExecuteScalarAsync<int>(
                productSql,
                new
                {
                    dto.CategoryID,
                    dto.Name,
                    dto.ProductCode,
                    dto.Unit,
                    dto.CostPrice,
                    dto.SalesPrice,
                    dto.Barcode,
                    dto.CriticalStock,
                    dto.Description,
                    StockQty = totalStock
                },
                tran
            );

            if (dto.Warehouses is not null && dto.Warehouses.Any())
            {
                const string warehouseSql = @"
INSERT INTO dbo.WarehouseStocks (WarehouseID, ProductID, StockQty)
VALUES (@WarehouseID, @ProductID, @StockQty);
";

                foreach (var wh in dto.Warehouses)
                {
                    await conn.ExecuteAsync(
                        warehouseSql,
                        new
                        {
                            WarehouseID = wh.WarehouseID,
                            ProductID = productId,
                            StockQty = wh.StockQty
                        },
                        tran
                    );
                }
            }

            tran.Commit();
            return productId;
        }
        catch
        {
            tran.Rollback();
            throw;
        }
    }

    public async Task<int> UpdateAsync(int id, ProductUpdateDto dto)
    {
        using var conn = _db.CreateConnection();
        conn.Open();

        using var tran = conn.BeginTransaction();

        try
        {
            var groupedWarehouses = dto.Warehouses?
    .GroupBy(x => x.WarehouseID)
    .Select(g => new
    {
        WarehouseID = g.Key,
        StockQty = g.Sum(x => x.StockQty)
    })
    .ToList() ?? new();

var totalStock = groupedWarehouses.Sum(x => x.StockQty);

            const string updateProductSql = @"
UPDATE dbo.Products
SET
    CategoryID = @CategoryID,
    Name = @Name,
    ProductCode = @ProductCode,
    Unit = @Unit,
    CostPrice = @CostPrice,
    SalesPrice = @SalesPrice,
    Barcode = @Barcode,
    CriticalStock = @CriticalStock,
    Description = @Description,
    StockQty = @StockQty
WHERE ProductID = @Id;
";

            var affected = await conn.ExecuteAsync(
                updateProductSql,
                new
                {
                    Id = id,
                    dto.CategoryID,
                    dto.Name,
                    dto.ProductCode,
                    dto.Unit,
                    dto.CostPrice,
                    dto.SalesPrice,
                    dto.Barcode,
                    dto.CriticalStock,
                    dto.Description,
                    StockQty = totalStock
                },
                tran
            );

            await conn.ExecuteAsync(
                "DELETE FROM dbo.WarehouseStocks WHERE ProductID = @ProductID;",
                new { ProductID = id },
                tran
            );

            if (dto.Warehouses is not null && dto.Warehouses.Any())
            {
                const string insertWarehouseSql = @"
INSERT INTO dbo.WarehouseStocks (WarehouseID, ProductID, StockQty)
VALUES (@WarehouseID, @ProductID, @StockQty);
";

                foreach (var wh in groupedWarehouses)
                {
                    await conn.ExecuteAsync(
                        insertWarehouseSql,
                        new
                        {
                            WarehouseID = wh.WarehouseID,
                            ProductID = id,
                            StockQty = wh.StockQty
                        },
                        tran
                    );
                }
            }

            tran.Commit();
            return affected;
        }
        catch
        {
            tran.Rollback();
            throw;
        }
    }

    public async Task<(bool ok, string? error, int affected)> DeleteAsync(int id)
    {
        using var conn = _db.CreateConnection();

        const string checkSql = @"SELECT COUNT(*) FROM dbo.sales_profit WHERE ProductID = @Id;";
        var usageCount = await conn.ExecuteScalarAsync<int>(checkSql, new { Id = id });
        if (usageCount > 0)
            return (false, "Bu ürün satışlarda kullanıldığı için silinemez.", 0);

        const string deleteWarehouseSql = @"DELETE FROM dbo.WarehouseStocks WHERE ProductID = @Id;";
        await conn.ExecuteAsync(deleteWarehouseSql, new { Id = id });

        const string deleteSql = @"DELETE FROM dbo.Products WHERE ProductID = @Id;";
        var affected = await conn.ExecuteAsync(deleteSql, new { Id = id });

        return (true, null, affected);
    }

    private record ProductBaseRow(
        int ProductID,
        int CategoryID,
        string CategoryName,
        string Name,
        string? ProductCode,
        string? Unit,
        decimal? CostPrice,
        decimal? SalesPrice,
        string? Barcode,
        decimal? CriticalStock,
        string? Description,
        decimal StockQty,
        DateTime CreatedAt
    );

    private record ProductWarehouseFlatRow(
        int ProductID,
        int WarehouseID,
        string WarehouseName,
        decimal StockQty
    );
}