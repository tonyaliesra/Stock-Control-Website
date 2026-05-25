using Dapper;
using System.Data;
using StockApi.Models;

namespace StockApi.Repositories;

public class PaymentsRepository
{
    private readonly IDbConnection _db;

    public PaymentsRepository(IDbConnection db) => _db = db;

    public async Task<IEnumerable<Payment>> GetByStatus(bool done)
    {
        var sql = @"
SELECT
  id             AS Id,
  payment_date   AS PaymentDate,
  description    AS Description,
  payment_type   AS PaymentType,
  payment_method AS PaymentMethod,
  amount         AS Amount,
  is_done        AS IsDone,
  customer_id    AS CustomerId,
  supplier_id    AS SupplierId
FROM dbo.payments
WHERE is_done = @done
ORDER BY payment_date DESC;";

        return await _db.QueryAsync<Payment>(sql, new { done });
    }

    // ✅ yeni ödeme her zaman pending olarak girsin
    public async Task<int> CreatePending(Payment p)
    {
        var sql = @"
INSERT INTO dbo.payments
 (payment_date, description, payment_type, payment_method, amount, is_done, customer_id, supplier_id)
VALUES
 (@PaymentDate, @Description, @PaymentType, @PaymentMethod, @Amount, 0, @CustomerId, @SupplierId);

SELECT CAST(SCOPE_IDENTITY() AS INT);";

        return await _db.ExecuteScalarAsync<int>(sql, p);
    }

    public async Task<int> MarkDone(int id)
    {
        var sql = "UPDATE dbo.payments SET is_done = 1 WHERE id = @id;";
        return await _db.ExecuteAsync(sql, new { id });
    }

    // ✅ geri al
    public async Task<int> MarkPending(int id)
    {
        var sql = "UPDATE dbo.payments SET is_done = 0 WHERE id = @id;";
        return await _db.ExecuteAsync(sql, new { id });
    }

    public async Task<int> Delete(int id)
    {
        var sql = "DELETE FROM dbo.payments WHERE id = @id;";
        return await _db.ExecuteAsync(sql, new { id });
    }

    public async Task<int> Update(int id, Payment p)
    {
        var sql = @"
UPDATE dbo.payments
SET
  payment_date   = @PaymentDate,
  description    = @Description,
  payment_type   = @PaymentType,
  payment_method = @PaymentMethod,
  amount         = @Amount,
  customer_id    = @CustomerId,
  supplier_id    = @SupplierId
WHERE id = @Id;";

        return await _db.ExecuteAsync(sql, new
        {
            Id = id,
            p.PaymentDate,
            p.Description,
            p.PaymentType,
            p.PaymentMethod,
            p.Amount,
            p.CustomerId,
            p.SupplierId
        });
    }

}
