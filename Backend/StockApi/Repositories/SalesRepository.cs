using Dapper;
using StockApi.Data;
using StockApi.Dtos;

namespace StockApi.Repositories;

public class SalesRepository
{
    private readonly Db _db;

    public SalesRepository(Db db)
    {
        _db = db;
    }

    // ✅ Artık limit yok
    public async Task<IEnumerable<dynamic>> GetLatestSales()
    {
        using var conn = _db.CreateConnection();

        var rows = await conn.QueryAsync(@"
            SELECT
              s.OrderID,
              s.OrderDate,
              s.UnitCost,
              s.Price,
              s.OrderQty,
              s.CostOfSales,
              s.Sales,
              s.Profit,
              s.Channel,
              s.PromotionName,
              s.ProductName,
              s.Manufacturer,
              s.ProductSubCategory,
              s.CategoryID,
              cat.Name AS ProductCategory,
              s.CustomerID,
              cu.FirstName,
              cu.LastName,
              (cu.FirstName + ' ' + cu.LastName) AS CustomerName,
              s.Region,
              s.City,
              s.Country,
              s.ProductID,
              s.PaymentReceived,
              s.PaymentDate,
              s.PaymentType,
              s.Note
            FROM dbo.sales_profit s
            LEFT JOIN dbo.Categories cat ON cat.CategoryID = s.CategoryID
            LEFT JOIN dbo.Customers cu ON cu.CustomerID = s.CustomerID
            ORDER BY s.OrderDate DESC
        ");

        return rows;
    }

    // ✅ Gün filtresi: [start, end)
    public async Task<IEnumerable<dynamic>> GetSalesByDate(DateTime day)
    {
        var start = day.Date;
        var end = start.AddDays(1);

        using var conn = _db.CreateConnection();

        var rows = await conn.QueryAsync(@"
            SELECT 
              s.OrderID,
              s.OrderDate,
              s.UnitCost,
              s.Price,
              s.OrderQty,
              s.CostOfSales,
              s.Sales,
              s.Profit,
              s.Channel,
              s.PromotionName,
              s.ProductName,
              s.Manufacturer,
              s.ProductSubCategory,
              s.CategoryID,
              cat.Name AS ProductCategory,
              s.CustomerID,
              cu.FirstName,
              cu.LastName,
              (cu.FirstName + ' ' + cu.LastName) AS CustomerName,
              s.Region,
              s.City,
              s.Country,
              s.ProductID,
              s.PaymentReceived,
              s.PaymentDate,
              s.PaymentType,
              s.Note
            FROM dbo.sales_profit s
            LEFT JOIN dbo.Categories cat ON cat.CategoryID = s.CategoryID
            LEFT JOIN dbo.Customers cu ON cu.CustomerID = s.CustomerID
            WHERE s.OrderDate >= @Start AND s.OrderDate < @End
            ORDER BY s.OrderDate
        ", new { Start = start, End = end });

        return rows;
    }

    public async Task<int> CreateSale(SalesCreateDto dto)
{
    using var conn = _db.CreateConnection();
    conn.Open();

    using var tran = conn.BeginTransaction();

    try
    {
        decimal remainingQty = dto.OrderQty;

        var warehouseStocks = (await conn.QueryAsync<dynamic>(@"
            SELECT 
                WarehouseID,
                StockQty
            FROM dbo.WarehouseStocks WITH (UPDLOCK, ROWLOCK)
            WHERE ProductID = @ProductID
              AND StockQty > 0
            ORDER BY NEWID();
        ", new { dto.ProductID }, tran)).ToList();

        var totalWarehouseStock = warehouseStocks.Sum(x => (decimal)x.StockQty);

        if (totalWarehouseStock < dto.OrderQty)
        {
            throw new Exception("Bu ürün için depolarda yeterli stok yok.");
        }

        foreach (var wh in warehouseStocks)
        {
            if (remainingQty <= 0)
                break;

            int warehouseId = wh.WarehouseID;
            decimal currentStock = wh.StockQty;

            decimal qtyToTake = currentStock >= remainingQty
                ? remainingQty
                : currentStock;

            await conn.ExecuteAsync(@"
                UPDATE dbo.WarehouseStocks
                SET StockQty = StockQty - @QtyToTake
                WHERE ProductID = @ProductID
                AND WarehouseID = @WarehouseID;
            ", new
            {
                dto.ProductID,
                WarehouseID = warehouseId,
                QtyToTake = qtyToTake
            }, tran);

            await conn.ExecuteAsync(@"
                INSERT INTO dbo.SaleWarehouseMovements
                    (OrderID, ProductID, WarehouseID, Quantity)
                VALUES
                    (@OrderID, @ProductID, @WarehouseID, @Quantity);
            ", new
            {
                dto.OrderID,
                dto.ProductID,
                WarehouseID = warehouseId,
                Quantity = qtyToTake
            }, tran);

            remainingQty -= qtyToTake;
        }

        const string insertSaleSql = @"
            INSERT INTO dbo.sales_profit
            (OrderID, OrderDate, UnitCost, Price, OrderQty, CostOfSales, Sales, Profit,
             Channel, PromotionName, ProductName, Manufacturer, ProductSubCategory,
             ProductCategory, CategoryID, CustomerID,
             Region, City, Country,
             ProductID, PaymentReceived, PaymentDate, PaymentType, Note)
            VALUES (
                @OrderID,
                @OrderDate,
                @UnitCost,
                @Price,
                @OrderQty,
                @CostOfSales,
                @Sales,
                @Profit,
                @Channel,
                @PromotionName,
                @ProductName,
                @Manufacturer,
                @ProductSubCategory,
                (SELECT Name FROM dbo.Categories WHERE CategoryID = @CategoryID),
                @CategoryID,
                @CustomerID,
                @Region,
                @City,
                @Country,
                @ProductID,
                @PaymentReceived,
                @PaymentDate,
                @PaymentType,
                @Note
            );
        ";

        var affected = await conn.ExecuteAsync(insertSaleSql, dto, tran);

        await conn.ExecuteAsync(@"
            UPDATE dbo.Products
            SET StockQty = ISNULL((
                SELECT SUM(ws.StockQty)
                FROM dbo.WarehouseStocks ws
                WHERE ws.ProductID = @ProductID
            ), 0)
            WHERE ProductID = @ProductID;
        ", new { dto.ProductID }, tran);

        tran.Commit();
        return affected;
    }
    catch
    {
        tran.Rollback();
        throw;
    }
}

public async Task<int> UpdateSale(string orderId, SalesUpdateDto dto)
{
    using var conn = _db.CreateConnection();
    conn.Open();

    using var tran = conn.BeginTransaction();

    try
    {
        var oldSale = await conn.QueryFirstOrDefaultAsync<dynamic>(@"
            SELECT ProductID
            FROM dbo.sales_profit
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran);

        if (oldSale == null)
        {
            tran.Rollback();
            return 0;
        }

        int oldProductId = oldSale.ProductID;
        int newProductId = dto.ProductID;

        // 1) Bu siparişin daha önce düşürdüğü stokları geri koy
        var oldMovements = (await conn.QueryAsync<dynamic>(@"
            SELECT ProductID, WarehouseID, Quantity
            FROM dbo.SaleWarehouseMovements
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran)).ToList();

        foreach (var m in oldMovements)
        {
            await conn.ExecuteAsync(@"
                UPDATE dbo.WarehouseStocks
                SET StockQty = StockQty + @Quantity
                WHERE ProductID = @ProductID
                  AND WarehouseID = @WarehouseID;
            ", new
            {
                ProductID = (int)m.ProductID,
                WarehouseID = (int)m.WarehouseID,
                Quantity = (decimal)m.Quantity
            }, tran);
        }

        await conn.ExecuteAsync(@"
            DELETE FROM dbo.SaleWarehouseMovements
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran);

        // 2) Yeni güncel sipariş miktarını depolardan tekrar düş ve hareket kaydı oluştur
        await DecreaseWarehouseStockAndRecordAsync(
            conn,
            tran,
            orderId,
            dto.ProductID,
            dto.OrderQty
        );

        // 3) Sipariş kaydını güncelle
        var affected = await conn.ExecuteAsync(@"
            UPDATE dbo.sales_profit
            SET
                OrderDate = @OrderDate,
                UnitCost = @UnitCost,
                Price = @Price,
                OrderQty = @OrderQty,
                CostOfSales = @CostOfSales,
                Sales = @Sales,
                Profit = @Profit,
                Channel = @Channel,
                PromotionName = @PromotionName,
                ProductName = @ProductName,
                Manufacturer = @Manufacturer,
                ProductSubCategory = @ProductSubCategory,
                ProductCategory = (SELECT Name FROM dbo.Categories WHERE CategoryID = @CategoryID),
                CategoryID = @CategoryID,
                CustomerID = @CustomerID,
                Region = @Region,
                City = @City,
                Country = @Country,
                ProductID = @ProductID,
                PaymentReceived = @PaymentReceived,
                PaymentDate = @PaymentDate,
                PaymentType = @PaymentType,
                Note = @Note
            WHERE OrderID = @OrderID;
        ", new
        {
            OrderID = orderId,
            dto.OrderDate,
            dto.UnitCost,
            dto.Price,
            dto.OrderQty,
            dto.CostOfSales,
            dto.Sales,
            dto.Profit,
            dto.Channel,
            dto.PromotionName,
            dto.ProductName,
            dto.Manufacturer,
            dto.ProductSubCategory,
            dto.CategoryID,
            dto.CustomerID,
            dto.Region,
            dto.City,
            dto.Country,
            dto.ProductID,
            dto.PaymentReceived,
            dto.PaymentDate,
            dto.PaymentType,
            dto.Note
        }, tran);

        await SyncProductStockAsync(conn, tran, oldProductId);

        if (oldProductId != newProductId)
            await SyncProductStockAsync(conn, tran, newProductId);

        tran.Commit();
        return affected;
    }
    catch
    {
        tran.Rollback();
        throw;
    }
}

public async Task<int> CancelSale(string orderId)
{
    using var conn = _db.CreateConnection();
    conn.Open();

    using var tran = conn.BeginTransaction();

    try
    {
        var sale = await conn.QueryFirstOrDefaultAsync<dynamic>(@"
            SELECT OrderID, ProductID
            FROM dbo.sales_profit
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran);

        if (sale == null)
        {
            tran.Rollback();
            return 0;
        }

        int productId = sale.ProductID;

        var movements = (await conn.QueryAsync<dynamic>(@"
            SELECT ProductID, WarehouseID, Quantity
            FROM dbo.SaleWarehouseMovements
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran)).ToList();

        if (!movements.Any())
        {
            throw new Exception("Bu sipariş için depo hareket kaydı bulunamadı. Eski siparişlerde hangi depodan düşüldüğü bilinmediği için otomatik iptal yapılamaz.");
        }

        foreach (var m in movements)
        {
            await conn.ExecuteAsync(@"
                UPDATE dbo.WarehouseStocks
                SET StockQty = StockQty + @Quantity
                WHERE ProductID = @ProductID
                  AND WarehouseID = @WarehouseID;
            ", new
            {
                ProductID = (int)m.ProductID,
                WarehouseID = (int)m.WarehouseID,
                Quantity = (decimal)m.Quantity
            }, tran);
        }

        await conn.ExecuteAsync(@"
            DELETE FROM dbo.SaleWarehouseMovements
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran);

        var affected = await conn.ExecuteAsync(@"
            DELETE FROM dbo.sales_profit
            WHERE OrderID = @OrderID;
        ", new { OrderID = orderId }, tran);

        await SyncProductStockAsync(conn, tran, productId);

        tran.Commit();
        return affected;
    }
    catch
    {
        tran.Rollback();
        throw;
    }
}

private async Task DecreaseWarehouseStockAsync(
    System.Data.IDbConnection conn,
    System.Data.IDbTransaction tran,
    int productId,
    int qty
)
{
    decimal remainingQty = qty;

    var warehouseStocks = (await conn.QueryAsync<dynamic>(@"
        SELECT WarehouseID, StockQty
        FROM dbo.WarehouseStocks WITH (UPDLOCK, ROWLOCK)
        WHERE ProductID = @ProductID
          AND StockQty > 0
        ORDER BY NEWID();
    ", new { ProductID = productId }, tran)).ToList();

    var totalStock = warehouseStocks.Sum(x => (decimal)x.StockQty);

    if (totalStock < qty)
        throw new Exception("Bu ürün için depolarda yeterli stok yok.");

    foreach (var wh in warehouseStocks)
    {
        if (remainingQty <= 0)
            break;

        int warehouseId = wh.WarehouseID;
        decimal currentStock = wh.StockQty;

        decimal qtyToTake = currentStock >= remainingQty
            ? remainingQty
            : currentStock;

        await conn.ExecuteAsync(@"
            UPDATE dbo.WarehouseStocks
            SET StockQty = StockQty - @QtyToTake
            WHERE ProductID = @ProductID
              AND WarehouseID = @WarehouseID;
        ", new
        {
            ProductID = productId,
            WarehouseID = warehouseId,
            QtyToTake = qtyToTake
        }, tran);

        remainingQty -= qtyToTake;
    }
}

private async Task DecreaseWarehouseStockAndRecordAsync(
    System.Data.IDbConnection conn,
    System.Data.IDbTransaction tran,
    string orderId,
    int productId,
    int qty
)
{
    decimal remainingQty = qty;

    var warehouseStocks = (await conn.QueryAsync<dynamic>(@"
        SELECT WarehouseID, StockQty
        FROM dbo.WarehouseStocks WITH (UPDLOCK, ROWLOCK)
        WHERE ProductID = @ProductID
          AND StockQty > 0
        ORDER BY NEWID();
    ", new { ProductID = productId }, tran)).ToList();

    var totalStock = warehouseStocks.Sum(x => (decimal)x.StockQty);

    if (totalStock < qty)
        throw new Exception("Bu ürün için depolarda yeterli stok yok.");

    foreach (var wh in warehouseStocks)
    {
        if (remainingQty <= 0)
            break;

        int warehouseId = wh.WarehouseID;
        decimal currentStock = wh.StockQty;

        decimal qtyToTake = currentStock >= remainingQty
            ? remainingQty
            : currentStock;

        await conn.ExecuteAsync(@"
            UPDATE dbo.WarehouseStocks
            SET StockQty = StockQty - @QtyToTake
            WHERE ProductID = @ProductID
              AND WarehouseID = @WarehouseID;
        ", new
        {
            ProductID = productId,
            WarehouseID = warehouseId,
            QtyToTake = qtyToTake
        }, tran);

        await conn.ExecuteAsync(@"
            INSERT INTO dbo.SaleWarehouseMovements
                (OrderID, ProductID, WarehouseID, Quantity)
            VALUES
                (@OrderID, @ProductID, @WarehouseID, @Quantity);
        ", new
        {
            OrderID = orderId,
            ProductID = productId,
            WarehouseID = warehouseId,
            Quantity = qtyToTake
        }, tran);

        remainingQty -= qtyToTake;
    }
}

private async Task IncreaseWarehouseStockAsync(
    System.Data.IDbConnection conn,
    System.Data.IDbTransaction tran,
    int productId,
    int qty
)
{
    var warehouseId = await conn.ExecuteScalarAsync<int?>(@"
        SELECT TOP 1 WarehouseID
        FROM dbo.WarehouseStocks
        WHERE ProductID = @ProductID
        ORDER BY WarehouseID;
    ", new { ProductID = productId }, tran);

    if (warehouseId == null)
        throw new Exception("Bu ürün için depo kaydı bulunamadı.");

    await conn.ExecuteAsync(@"
        UPDATE dbo.WarehouseStocks
        SET StockQty = StockQty + @Qty
        WHERE ProductID = @ProductID
          AND WarehouseID = @WarehouseID;
    ", new
    {
        ProductID = productId,
        WarehouseID = warehouseId.Value,
        Qty = qty
    }, tran);
}

private async Task SyncProductStockAsync(
    System.Data.IDbConnection conn,
    System.Data.IDbTransaction tran,
    int productId
)
{
    await conn.ExecuteAsync(@"
        UPDATE dbo.Products
        SET StockQty = ISNULL((
            SELECT SUM(ws.StockQty)
            FROM dbo.WarehouseStocks ws
            WHERE ws.ProductID = @ProductID
        ), 0)
        WHERE ProductID = @ProductID;
    ", new { ProductID = productId }, tran);
}
}
