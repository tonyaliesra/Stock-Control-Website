using Dapper;
using StockApi.Data;
using System.Text;
using StockApi.Dtos;

namespace StockApi.Repositories;

public class StockRepository
{
    private readonly Db _db;
    public StockRepository(Db db) => _db = db;

    public async Task<IEnumerable<StockByCategoryRow>> GetStockByCategoryAsync(string metric)
    {
        using var conn = _db.CreateConnection();

        var sql = metric.ToLowerInvariant() switch
        {
            "quantity" => @"
SELECT c.Name AS CategoryName, SUM(p.StockQty) AS Value
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.Name
ORDER BY c.Name;",
            "value" => @"
SELECT c.Name AS CategoryName, SUM(p.StockQty * ISNULL(p.CostPrice, 0)) AS Value
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.Name
ORDER BY c.Name;",
            "critical" => @"
SELECT c.Name AS CategoryName, COUNT(*) AS Value
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE p.CriticalStock IS NOT NULL AND p.StockQty <= p.CriticalStock
GROUP BY c.Name
ORDER BY c.Name;",
            _ => ""
        };

        if (string.IsNullOrEmpty(sql))
            throw new ArgumentException("Geçersiz metric. quantity | value | critical olmalı.");

        return await conn.QueryAsync<StockByCategoryRow>(sql);
    }

    public async Task<IEnumerable<WarehouseStockRow>> GetWarehouseStocksAsync(
        string? search,
        string? warehouse,
        string? status,
        int page,
        int pageSize
    )
    {
        using var conn = _db.CreateConnection();

        if (page < 1) page = 1;
        if (pageSize < 1) pageSize = 100;
        if (pageSize > 500) pageSize = 500;

        var sql = new StringBuilder(@"
SELECT
    w.WarehouseID,
    w.WarehouseName,
    w.WarehouseCode,
    p.ProductID,
    p.ProductCode,
    p.Name AS ProductName,
    c.Name AS CategoryName,
    p.Unit,
    ws.StockQty,
    p.CriticalStock,
    CASE
        WHEN ws.StockQty = 0 THEN 'Stok Yok'
        WHEN p.CriticalStock IS NOT NULL AND ws.StockQty <= p.CriticalStock THEN 'Kritik'
        ELSE 'Normal'
    END AS Durum
FROM dbo.WarehouseStocks ws
INNER JOIN dbo.Warehouses w ON ws.WarehouseID = w.WarehouseID
INNER JOIN dbo.Products p ON ws.ProductID = p.ProductID
LEFT JOIN dbo.Categories c ON p.CategoryID = c.CategoryID
WHERE 1 = 1
");

        var parameters = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql.AppendLine(@"
AND (
       p.Name LIKE @Search
    OR p.ProductCode LIKE @Search
    OR c.Name LIKE @Search
    OR w.WarehouseName LIKE @Search
)");
            parameters.Add("@Search", $"%{search.Trim()}%");
        }

        if (!string.IsNullOrWhiteSpace(warehouse) && warehouse != "Tümü")
        {
            sql.AppendLine("AND w.WarehouseName = @Warehouse");
            parameters.Add("@Warehouse", warehouse.Trim());
        }

        if (!string.IsNullOrWhiteSpace(status) && status != "Tümü")
        {
           if (status == "Kritik")
    sql.AppendLine("AND ws.StockQty > 0 AND p.CriticalStock IS NOT NULL AND ws.StockQty <= p.CriticalStock");
else if (status == "Stok Yok")
    sql.AppendLine("AND ws.StockQty = 0");
else if (status == "Normal")
    sql.AppendLine("AND ws.StockQty > 0 AND (p.CriticalStock IS NULL OR ws.StockQty > p.CriticalStock)");
        }

        var offset = (page - 1) * pageSize;

        sql.AppendLine("ORDER BY w.WarehouseName, p.Name");
        sql.AppendLine("OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;");

        parameters.Add("@Offset", offset);
        parameters.Add("@PageSize", pageSize);

        return await conn.QueryAsync<WarehouseStockRow>(sql.ToString(), parameters);
    }

        public async Task<IEnumerable<WarehouseLookupRow>> GetWarehousesAsync()
        {
            using var conn = _db.CreateConnection();

            const string sql = @"
        SELECT
            WarehouseID,
            WarehouseName
        FROM dbo.Warehouses
        ORDER BY WarehouseName;
        ";

            return await conn.QueryAsync<WarehouseLookupRow>(sql);
        }

    public async Task<int> AddWarehouseAsync(
        string warehouseName,
        string warehouseCode,
        string? address
    )
    {
        using var conn = _db.CreateConnection();

        const string checkSql = @"
SELECT COUNT(1)
FROM dbo.Warehouses
WHERE WarehouseCode = @WarehouseCode;
";

        var exists = await conn.ExecuteScalarAsync<int>(checkSql, new
        {
            WarehouseCode = warehouseCode
        });

        if (exists > 0)
            throw new InvalidOperationException("Aynı depo koduna sahip kayıt zaten mevcut.");

        const string sql = @"
INSERT INTO dbo.Warehouses
(
    WarehouseName,
    WarehouseCode,
    Address,
    CreatedAt
)
VALUES
(
    @WarehouseName,
    @WarehouseCode,
    @Address,
    GETDATE()
);

SELECT CAST(SCOPE_IDENTITY() AS INT);
";

        return await conn.ExecuteScalarAsync<int>(sql, new
        {
            WarehouseName = warehouseName,
            WarehouseCode = warehouseCode,
            Address = address
        });
    }

    public async Task<WarehouseSummaryRow> GetWarehouseSummaryAsync(
        string? search,
        string? warehouse,
        string? status
    )
    {
        using var conn = _db.CreateConnection();

        var sql = new StringBuilder(@"
SELECT
    COUNT(DISTINCT w.WarehouseID) AS TotalWarehouse,
    COUNT(*) AS TotalProductRecord,
        ISNULL(SUM(ws.StockQty), 0) AS TotalStock,
    SUM(CASE
            WHEN ws.StockQty > 0
             AND p.CriticalStock IS NOT NULL
             AND ws.StockQty <= p.CriticalStock THEN 1
            ELSE 0
        END) AS CriticalStockCount,
    SUM(CASE WHEN ws.StockQty = 0 THEN 1 ELSE 0 END) AS OutOfStockCount,
    ISNULL((
    SELECT SUM(s.Sales)
    FROM dbo.sales_profit s
    WHERE YEAR(s.OrderDate) = YEAR(GETDATE())
      AND MONTH(s.OrderDate) = MONTH(GETDATE())
), 0) AS MonthlySalesAmount
FROM dbo.WarehouseStocks ws
INNER JOIN dbo.Warehouses w ON ws.WarehouseID = w.WarehouseID
INNER JOIN dbo.Products p ON ws.ProductID = p.ProductID
LEFT JOIN dbo.Categories c ON p.CategoryID = c.CategoryID
WHERE 1 = 1
");

        var parameters = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql.AppendLine(@"
AND (
       p.Name LIKE @Search
    OR p.ProductCode LIKE @Search
    OR c.Name LIKE @Search
    OR w.WarehouseName LIKE @Search
)");
            parameters.Add("@Search", $"%{search.Trim()}%");
        }

        if (!string.IsNullOrWhiteSpace(warehouse) && warehouse != "Tümü")
        {
            sql.AppendLine("AND w.WarehouseName = @Warehouse");
            parameters.Add("@Warehouse", warehouse.Trim());
        }

        if (!string.IsNullOrWhiteSpace(status) && status != "Tümü")
        {
           if (status == "Kritik")
    sql.AppendLine("AND ws.StockQty > 0 AND p.CriticalStock IS NOT NULL AND ws.StockQty <= p.CriticalStock");
else if (status == "Stok Yok")
    sql.AppendLine("AND ws.StockQty = 0");
else if (status == "Normal")
    sql.AppendLine("AND ws.StockQty > 0 AND (p.CriticalStock IS NULL OR ws.StockQty > p.CriticalStock)");
        }

        return await conn.QueryFirstAsync<WarehouseSummaryRow>(sql.ToString(), parameters);
    }

    public async Task<IEnumerable<CriticalStockRow>> GetCriticalProductsAsync()
    {
        using var conn = _db.CreateConnection();

        const string sql = @"
SELECT
    c.Name AS CategoryName,
    p.Name AS ProductName,
    p.StockQty,
    p.CriticalStock
FROM dbo.Products p
INNER JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE p.CriticalStock IS NOT NULL AND p.StockQty <= p.CriticalStock
ORDER BY c.Name, p.Name;
";
        return await conn.QueryAsync<CriticalStockRow>(sql);
    }
}

public record StockByCategoryRow(string CategoryName, decimal Value);

public record CriticalStockRow(
    string CategoryName,
    string ProductName,
    decimal StockQty,
    decimal? CriticalStock
);

public record WarehouseStockRow(
    int WarehouseID,
    string WarehouseName,
    string WarehouseCode,
    int ProductID,
    string ProductCode,
    string ProductName,
    string CategoryName,
    string? Unit,
    decimal StockQty,
    decimal? CriticalStock,
    string Durum
);

public record WarehouseSummaryRow(
    int TotalWarehouse,
    int TotalProductRecord,
    decimal TotalStock,
    int CriticalStockCount,
    int OutOfStockCount,
    decimal MonthlySalesAmount
);