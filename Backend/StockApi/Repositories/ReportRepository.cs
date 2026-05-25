using Dapper;
using StockApi.Data;
using StockApi.Dtos;

namespace StockApi.Repositories;

public class ReportRepository : IReportRepository
{
    private readonly Db _db;

    public ReportRepository(Db db)
    {
        _db = db;
    }

public async Task<ReportKpiRow> GetKpisAsync(ReportFilterDto filter)
{
    using var conn = _db.CreateConnection();

    const string sql = @"
WITH ProductStock AS
(
    SELECT
        p.ProductID,
        p.Name,
        p.CostPrice,
        p.SalesPrice,
        p.CriticalStock,
        p.CategoryID,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(p.StockQty, 0)
            ELSE ISNULL(SUM(CASE WHEN ws.WarehouseID = @WarehouseId THEN ws.StockQty ELSE 0 END), 0)
        END AS StockQty,
        MAX(CASE WHEN ws.WarehouseID = @WarehouseId THEN 1 ELSE 0 END) AS HasWarehouseRow
    FROM Products p
    LEFT JOIN WarehouseStocks ws
        ON ws.ProductID = p.ProductID
    GROUP BY
        p.ProductID,
        p.Name,
        p.CostPrice,
        p.SalesPrice,
        p.CriticalStock,
        p.CategoryID,
        p.StockQty
),
FilteredSales AS
(
    SELECT DISTINCT sp.ProductID
    FROM sales_profit sp
    WHERE
        (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
        AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
FilteredProducts AS
(
    SELECT ps.*
    FROM ProductStock ps
    WHERE
        (@WarehouseId IS NULL OR ps.HasWarehouseRow = 1)
        AND
        (
            (
                @StartDate IS NULL
                AND @EndDate IS NULL
                AND @CustomerId IS NULL
                AND @SupplierId IS NULL
                AND (@Category IS NULL OR @Category = '')
                AND (@PaymentMethod IS NULL OR @PaymentMethod = '')
            )
            OR EXISTS
            (
                SELECT 1
                FROM FilteredSales fs
                WHERE fs.ProductID = ps.ProductID
            )
        )
)
SELECT
    COUNT(*) AS TotalProducts,
    ISNULL(SUM(ISNULL(StockQty, 0)), 0) AS TotalStockQty,
    SUM(CASE
            WHEN ISNULL(StockQty, 0) > 0
                 AND ISNULL(CriticalStock, 0) > 0
                 AND ISNULL(StockQty, 0) <= ISNULL(CriticalStock, 0) THEN 1
            ELSE 0
        END) AS CriticalProducts,
    ISNULL(SUM(ISNULL(StockQty, 0) * ISNULL(CostPrice, 0)), 0) AS TotalStockValue,
    SUM(CASE
            WHEN ISNULL(StockQty, 0) = 0 THEN 1
            ELSE 0
        END) AS OutOfStockProducts,
    ISNULL(SUM(ISNULL(StockQty, 0) * ISNULL(SalesPrice, 0)), 0) AS PotentialSalesValue
FROM FilteredProducts;
";

    return await conn.QueryFirstAsync<ReportKpiRow>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });
}


public async Task<ReportPerformanceDto> GetReportPerformanceAsync(ReportFilterDto filter)
{
    const string sql = @"
WITH ProductStock AS
(
    SELECT
        p.ProductID,
        p.CostPrice,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(p.StockQty, 0)
            ELSE ISNULL(SUM(CASE WHEN ws.WarehouseID = @WarehouseId THEN ws.StockQty ELSE 0 END), 0)
        END AS StockQty,
        MAX(CASE WHEN ws.WarehouseID = @WarehouseId THEN 1 ELSE 0 END) AS HasWarehouseRow
    FROM Products p
    LEFT JOIN WarehouseStocks ws
        ON ws.ProductID = p.ProductID
    GROUP BY
        p.ProductID,
        p.CostPrice,
        p.StockQty
),
FilteredSales AS
(
    SELECT
        sp.ProductID,
        sp.OrderDate,
        sp.CustomerID,
        sp.SupplierID,
        sp.ProductCategory,
        sp.CostOfSales,
        sp.Sales,
        sp.PaymentType
    FROM sales_profit sp
    WHERE
        (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
        AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
FilteredProductIds AS
(
    SELECT DISTINCT ProductID
    FROM FilteredSales
),
FilteredInventory AS
(
    SELECT ps.*
    FROM ProductStock ps
    WHERE
        (@WarehouseId IS NULL OR ps.HasWarehouseRow = 1)
        AND
        (
            (
                @StartDate IS NULL
                AND @EndDate IS NULL
                AND @CustomerId IS NULL
                AND @SupplierId IS NULL
                AND (@Category IS NULL OR @Category = '')
                AND (@PaymentMethod IS NULL OR @PaymentMethod = '')
            )
            OR EXISTS
            (
                SELECT 1
                FROM FilteredProductIds f
                WHERE f.ProductID = ps.ProductID
            )
        )
),
CurrentInventory AS
(
    SELECT
        ISNULL(SUM(ISNULL(StockQty, 0) * ISNULL(CostPrice, 0)), 0) AS CurrentInventoryValue
    FROM FilteredInventory
),
SalesData AS
(
    SELECT
        ISNULL(SUM(ISNULL(CostOfSales, 0)), 0) AS TotalCostOfSales,
        ISNULL(SUM(ISNULL(Sales, 0)), 0) AS TotalSalesValue
    FROM FilteredSales
)
SELECT
    CAST(
        CASE
            WHEN ci.CurrentInventoryValue = 0 THEN 0
            ELSE sd.TotalCostOfSales / ci.CurrentInventoryValue
        END
    AS decimal(18,2)) AS InventoryTurnoverRatio,

    CAST(
        CASE
            WHEN sd.TotalCostOfSales = 0 OR ci.CurrentInventoryValue = 0 THEN 0
            ELSE 365.0 / (sd.TotalCostOfSales / ci.CurrentInventoryValue)
        END
    AS decimal(18,2)) AS DaysOfInventory,

    CAST(
        CASE
            WHEN sd.TotalSalesValue = 0 THEN 0
            ELSE ci.CurrentInventoryValue / sd.TotalSalesValue
        END
    AS decimal(18,2)) AS StockToSalesRatio,

    CAST(ci.CurrentInventoryValue AS decimal(18,2)) AS CurrentInventoryValue,
    CAST(sd.TotalCostOfSales AS decimal(18,2)) AS TotalCostOfSales,
    CAST(sd.TotalSalesValue AS decimal(18,2)) AS TotalSalesValue
FROM CurrentInventory ci
CROSS JOIN SalesData sd;
";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryFirstOrDefaultAsync<ReportPerformanceDto>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });

    return result ?? new ReportPerformanceDto();
}



public async Task<IEnumerable<TopValuableProductDto>> GetTopValuableProductsAsync(ReportFilterDto filter)
{
    const string sql = @"
WITH ProductStock AS
(
    SELECT
        p.ProductID,
        p.Name,
        p.CostPrice,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(p.StockQty, 0)
            ELSE ISNULL(SUM(CASE WHEN ws.WarehouseID = @WarehouseId THEN ws.StockQty ELSE 0 END), 0)
        END AS StockQty,
        MAX(CASE WHEN ws.WarehouseID = @WarehouseId THEN 1 ELSE 0 END) AS HasWarehouseRow
    FROM Products p
    LEFT JOIN WarehouseStocks ws
        ON ws.ProductID = p.ProductID
    GROUP BY
        p.ProductID,
        p.Name,
        p.CostPrice,
        p.StockQty
),
FilteredSales AS
(
    SELECT DISTINCT sp.ProductID
    FROM sales_profit sp
    WHERE
        (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
        AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
FilteredProducts AS
(
    SELECT ps.*
    FROM ProductStock ps
    WHERE
        ISNULL(ps.StockQty, 0) > 0
        AND (@WarehouseId IS NULL OR ps.HasWarehouseRow = 1)
        AND
        (
            (
                @StartDate IS NULL
                AND @EndDate IS NULL
                AND @CustomerId IS NULL
                AND @SupplierId IS NULL
                AND (@Category IS NULL OR @Category = '')
                AND (@PaymentMethod IS NULL OR @PaymentMethod = '')
            )
            OR EXISTS
            (
                SELECT 1
                FROM FilteredSales fs
                WHERE fs.ProductID = ps.ProductID
            )
        )
)
SELECT TOP 5
    ProductID AS ProductId,
    Name AS ProductName,
    ISNULL(StockQty, 0) AS StockQty,
    ISNULL(CostPrice, 0) AS CostPrice,
    CAST(ISNULL(StockQty, 0) * ISNULL(CostPrice, 0) AS decimal(18,2)) AS StockValue
FROM FilteredProducts
ORDER BY StockValue DESC, Name ASC;
";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<TopValuableProductDto>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });

    return result;
}

    public async Task<List<FilterOptionDto>> GetPaymentMethodsAsync()
{
    const string sql = @"
        SELECT DISTINCT
            payment_method AS Value,
            payment_method AS Label
        FROM payments
        WHERE payment_method IS NOT NULL AND LTRIM(RTRIM(payment_method)) <> ''
        ORDER BY payment_method;
    ";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<FilterOptionDto>(sql);
    return result.ToList();
}

public async Task<List<FilterOptionDto>> GetPaymentTypesAsync()
{
    const string sql = @"
        SELECT DISTINCT
            payment_type AS Value,
            payment_type AS Label
        FROM payments
        WHERE payment_type IS NOT NULL AND LTRIM(RTRIM(payment_type)) <> ''
        ORDER BY payment_type;
    ";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<FilterOptionDto>(sql);
    return result.ToList();
}

public async Task<List<IdNameOptionDto>> GetCustomersAsync()
{
    const string sql = @"
        SELECT
            CustomerID AS Id,
            LTRIM(RTRIM(
                ISNULL(FirstName, '') + ' ' + ISNULL(LastName, '')
            )) AS Name
        FROM customers
        ORDER BY Name;
    ";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<IdNameOptionDto>(sql);
    return result.ToList();
}
public async Task<List<IdNameOptionDto>> GetSuppliersAsync()
{
    const string sql = @"
        SELECT
            SupplierID AS Id,
            Name
        FROM Suppliers
        ORDER BY Name;
    ";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<IdNameOptionDto>(sql);
    return result.ToList();
}


public async Task<List<IdNameOptionDto>> GetWarehousesAsync()
{
    const string sql = @"
        SELECT
            WarehouseID AS Id,
            WarehouseName AS Name
        FROM Warehouses
        ORDER BY WarehouseName;
    ";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<IdNameOptionDto>(sql);
    return result.ToList();
}

public async Task<IEnumerable<WarehouseStockChartDto>> GetStockByWarehouseAsync(ReportFilterDto filter)
{
    const string sql = @"
WITH ProductStock AS
(
    SELECT
        ws.WarehouseID,
        w.WarehouseName,
        p.ProductID,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(ws.StockQty, 0)
            WHEN ws.WarehouseID = @WarehouseId THEN ISNULL(ws.StockQty, 0)
            ELSE 0
        END AS StockQty
    FROM WarehouseStocks ws
    INNER JOIN Warehouses w ON w.WarehouseID = ws.WarehouseID
    INNER JOIN Products p ON p.ProductID = ws.ProductID
),
FilteredSales AS
(
    SELECT DISTINCT sp.ProductID
    FROM sales_profit sp
    WHERE
        (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
        AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
FilteredRows AS
(
    SELECT ps.*
    FROM ProductStock ps
    WHERE
        (@WarehouseId IS NULL OR ps.WarehouseID = @WarehouseId)
        AND
        (
            (
                @StartDate IS NULL
                AND @EndDate IS NULL
                AND @CustomerId IS NULL
                AND @SupplierId IS NULL
                AND (@Category IS NULL OR @Category = '')
                AND (@PaymentMethod IS NULL OR @PaymentMethod = '')
            )
            OR EXISTS
            (
                SELECT 1
                FROM FilteredSales fs
                WHERE fs.ProductID = ps.ProductID
            )
        )
)
SELECT
    WarehouseName,
    CAST(SUM(ISNULL(StockQty, 0)) AS decimal(18,2)) AS TotalStock
FROM FilteredRows
GROUP BY WarehouseName
ORDER BY TotalStock DESC, WarehouseName ASC;
";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<WarehouseStockChartDto>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });

    return result;
}

public async Task<IEnumerable<CategoryPerformanceChartDto>> GetCategoryPerformanceAsync(ReportFilterDto filter)
{
    const string sql = @"
WITH ProductStock AS
(
    SELECT
        p.ProductID,
        p.CategoryID,
        p.CostPrice,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(p.StockQty, 0)
            ELSE ISNULL(SUM(CASE WHEN ws.WarehouseID = @WarehouseId THEN ws.StockQty ELSE 0 END), 0)
        END AS StockQty,
        MAX(CASE WHEN ws.WarehouseID = @WarehouseId THEN 1 ELSE 0 END) AS HasWarehouseRow
    FROM Products p
    LEFT JOIN WarehouseStocks ws
        ON ws.ProductID = p.ProductID
    GROUP BY
        p.ProductID,
        p.CategoryID,
        p.CostPrice,
        p.StockQty
),
FilteredSales AS
(
    SELECT DISTINCT sp.ProductID
    FROM sales_profit sp
    WHERE
        (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
        AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
FilteredProducts AS
(
    SELECT ps.*
    FROM ProductStock ps
    WHERE
        (@WarehouseId IS NULL OR ps.HasWarehouseRow = 1)
        AND
        (
            (
                @StartDate IS NULL
                AND @EndDate IS NULL
                AND @CustomerId IS NULL
                AND @SupplierId IS NULL
                AND (@Category IS NULL OR @Category = '')
                AND (@PaymentMethod IS NULL OR @PaymentMethod = '')
            )
            OR EXISTS
            (
                SELECT 1
                FROM FilteredSales fs
                WHERE fs.ProductID = ps.ProductID
            )
        )
)
SELECT TOP 7
    c.Name AS CategoryName,
    CAST(SUM(ISNULL(fp.StockQty, 0) * ISNULL(fp.CostPrice, 0)) AS decimal(18,2)) AS TotalStockValue
FROM FilteredProducts fp
INNER JOIN Categories c ON c.CategoryID = fp.CategoryID
GROUP BY c.Name
ORDER BY TotalStockValue DESC, c.Name ASC;
";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<CategoryPerformanceChartDto>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });

    return result;
}

public async Task<List<IdNameOptionDto>> GetCategoriesAsync()
{
    using var conn = _db.CreateConnection();

    const string sql = @"
SELECT
    CategoryID AS Id,
    Name AS Name
FROM Categories
ORDER BY Name ASC;";

    var result = await conn.QueryAsync<IdNameOptionDto>(sql);
    return result.ToList();
}

public async Task<IEnumerable<SalesTrendPointDto>> GetSalesTrendAsync(ReportFilterDto filter, string period)
{
    using var conn = _db.CreateConnection();

    string groupSelect;
    string groupBy;
    string orderBy;

    if ((period ?? "").ToLower() == "daily")
    {
        groupSelect = "CONVERT(varchar(10), CAST(sp.OrderDate AS date), 104)";
        groupBy = "CAST(sp.OrderDate AS date)";
        orderBy = "CAST(sp.OrderDate AS date)";
    }
    else
    {
        groupSelect = "CONCAT(YEAR(sp.OrderDate), '-', RIGHT('0' + CAST(MONTH(sp.OrderDate) AS varchar(2)), 2))";
        groupBy = "YEAR(sp.OrderDate), MONTH(sp.OrderDate)";
        orderBy = "YEAR(sp.OrderDate), MONTH(sp.OrderDate)";
    }

    var sql = $@"
SELECT
    {groupSelect} AS Label,
    CAST(SUM(ISNULL(sp.Sales, 0)) AS decimal(18,2)) AS TotalSales
FROM sales_profit sp
WHERE
    (@StartDate IS NULL OR CAST(sp.OrderDate AS date) >= CAST(@StartDate AS date))
    AND (@EndDate IS NULL OR CAST(sp.OrderDate AS date) <= CAST(@EndDate AS date))
    AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
    AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
    AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
    AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
    AND (
        @WarehouseId IS NULL
        OR EXISTS (
            SELECT 1
            FROM WarehouseStocks ws
            WHERE ws.ProductID = sp.ProductID
              AND ws.WarehouseID = @WarehouseId
        )
    )
GROUP BY {groupBy}
ORDER BY {orderBy};";

    var result = await conn.QueryAsync<SalesTrendPointDto>(sql, new
    {
        StartDate = filter.StartDate,
        EndDate = filter.EndDate,
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId
    });

    return result;
}

public async Task<IEnumerable<DeadStockCategoryDto>> GetDeadStockByCategoryAsync(ReportFilterDto filter)
{
    const string sql = @"
WITH ProductStock AS
(
    SELECT
        p.ProductID,
        p.CategoryID,
        p.CostPrice,
        CASE
            WHEN @WarehouseId IS NULL THEN ISNULL(p.StockQty, 0)
            ELSE ISNULL(SUM(CASE WHEN ws.WarehouseID = @WarehouseId THEN ws.StockQty ELSE 0 END), 0)
        END AS StockQty,
        MAX(CASE WHEN ws.WarehouseID = @WarehouseId THEN 1 ELSE 0 END) AS HasWarehouseRow
    FROM Products p
    LEFT JOIN WarehouseStocks ws
        ON ws.ProductID = p.ProductID
    GROUP BY
        p.ProductID,
        p.CategoryID,
        p.CostPrice,
        p.StockQty
),
FilteredProducts AS
(
    SELECT ps.*
    FROM ProductStock ps
    INNER JOIN Categories c ON c.CategoryID = ps.CategoryID
    WHERE
        ISNULL(ps.StockQty, 0) > 0
        AND (@WarehouseId IS NULL OR ps.HasWarehouseRow = 1)
        AND (@Category IS NULL OR @Category = '' OR c.Name = @Category)
),
RecentSales AS
(
    SELECT DISTINCT sp.ProductID
    FROM sales_profit sp
    WHERE
        CAST(sp.OrderDate AS date) >= DATEADD(DAY, -@DeadStockDays, CAST(GETDATE() AS date))
        AND (@CustomerId IS NULL OR sp.CustomerID = @CustomerId)
        AND (@SupplierId IS NULL OR sp.SupplierID = @SupplierId)
        AND (@Category IS NULL OR @Category = '' OR sp.ProductCategory = @Category)
        AND (@PaymentMethod IS NULL OR @PaymentMethod = '' OR sp.PaymentType = @PaymentMethod)
),
DeadProducts AS
(
    SELECT fp.*
    FROM FilteredProducts fp
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM RecentSales rs
        WHERE rs.ProductID = fp.ProductID
    )
)
SELECT TOP 7
    c.Name AS CategoryName,
    CAST(SUM(ISNULL(dp.StockQty, 0) * ISNULL(dp.CostPrice, 0)) AS decimal(18,2)) AS DeadStockValue
FROM DeadProducts dp
INNER JOIN Categories c
    ON c.CategoryID = dp.CategoryID
GROUP BY c.Name
ORDER BY DeadStockValue DESC, c.Name ASC;
";

    using var conn = _db.CreateConnection();
    var result = await conn.QueryAsync<DeadStockCategoryDto>(sql, new
    {
        CustomerId = filter.CustomerId,
        SupplierId = filter.SupplierId,
        Category = filter.Category,
        PaymentMethod = filter.PaymentMethod,
        WarehouseId = filter.WarehouseId,
        DeadStockDays = filter.DeadStockDays ?? 90
    });

    return result;
}
}

public record ReportKpiRow(
    int TotalProducts,
    decimal TotalStockQty,
    int CriticalProducts,
    decimal TotalStockValue,
    int OutOfStockProducts,
    decimal PotentialSalesValue
);