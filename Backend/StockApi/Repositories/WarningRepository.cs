using Dapper;
using StockApi.Dtos;
using System.Data;

namespace StockApi.Repositories
{
    public class WarningRepository : IWarningRepository
    {
        private readonly IDbConnection _db;

        public WarningRepository(IDbConnection db)
        {
            _db = db;
        }

        public async Task<int> GetPaymentWarningCountAsync()
        {
            var sql = @"
                SELECT COUNT(*)
                FROM dbo.Payments
                WHERE is_done = 0
                  AND payment_date < DATEADD(DAY, -15, CAST(GETDATE() AS DATE));
            ";

            return await _db.ExecuteScalarAsync<int>(sql);
        }

        public async Task<IEnumerable<PaymentWarningDto>> GetPaymentWarningsAsync()
        {
            var sql = @"
                SELECT 
                    id AS Id,
                    payment_date AS PaymentDate,
                    description AS Description,
                    payment_type AS PaymentType,
                    payment_method AS PaymentMethod,
                    amount AS Amount,
                    DATEDIFF(DAY, payment_date, CAST(GETDATE() AS DATE)) AS DaysPassed
                FROM dbo.Payments
                WHERE is_done = 0
                  AND payment_date < DATEADD(DAY, -15, CAST(GETDATE() AS DATE))
                ORDER BY payment_date ASC;
            ";

            return await _db.QueryAsync<PaymentWarningDto>(sql);
        }

        public async Task<int> GetZeroStockWarningCountAsync()
        {
            var sql = @"
                SELECT COUNT(*)
                FROM dbo.Products p
                WHERE ISNULL((
                    SELECT SUM(ws.StockQty)
                    FROM dbo.WarehouseStocks ws
                    WHERE ws.ProductID = p.ProductID
                ), 0) = 0;
            ";

            return await _db.ExecuteScalarAsync<int>(sql);
        }

        public async Task<IEnumerable<StockWarningDto>> GetZeroStockWarningsAsync()
        {
            var sql = @"
                SELECT 
                    p.ProductID,
                    p.Name,
                    p.ProductCode,
                    p.Barcode,
                    ISNULL((
                        SELECT SUM(ws.StockQty)
                        FROM dbo.WarehouseStocks ws
                        WHERE ws.ProductID = p.ProductID
                    ), 0) AS StockQty
                FROM dbo.Products p
                WHERE ISNULL((
                    SELECT SUM(ws.StockQty)
                    FROM dbo.WarehouseStocks ws
                    WHERE ws.ProductID = p.ProductID
                ), 0) = 0
                ORDER BY p.Name;
            ";

            return await _db.QueryAsync<StockWarningDto>(sql);
        }

        public async Task<int> GetWarehouseWarningCountAsync()
        {
            var sql = @"
                SELECT COUNT(*)
                FROM dbo.WarehouseStocks ws
                INNER JOIN dbo.Products p ON p.ProductID = ws.ProductID
                INNER JOIN dbo.Warehouses w ON w.WarehouseID = ws.WarehouseID
                WHERE ws.StockQty = 0;
            ";

            return await _db.ExecuteScalarAsync<int>(sql);
        }

        public async Task<IEnumerable<WarehouseWarningDto>> GetWarehouseWarningsAsync()
        {
            var sql = @"
                SELECT
                    ISNULL(ws.WarehouseStockID, 0) AS WarehouseStockID,
                    w.WarehouseName,
                    w.WarehouseCode,
                    p.Name AS ProductName,
                    p.ProductCode,
                    p.Barcode,
                    ws.StockQty
                FROM dbo.WarehouseStocks ws
                INNER JOIN dbo.Products p ON p.ProductID = ws.ProductID
                INNER JOIN dbo.Warehouses w ON w.WarehouseID = ws.WarehouseID
                WHERE ws.StockQty = 0
                ORDER BY w.WarehouseName, p.Name;
            ";

            return await _db.QueryAsync<WarehouseWarningDto>(sql);
        }
    }
}