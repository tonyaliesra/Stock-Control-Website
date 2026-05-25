using System.Data;
using Dapper;
using StockApi.Data;
using StockApi.Models;

namespace StockApi.Repositories;

public class CustomerRepository
{
    private readonly Db _db;

    public CustomerRepository(Db db)
    {
        _db = db;
    }

    public async Task<IEnumerable<CustomerRow>> GetCustomers(string? search, string? sort)
    {
        using IDbConnection conn = _db.CreateConnection();

        var sql = @"
SELECT CustomerID, FirstName, LastName, NationalId, Phone, [Address], Balance, CreatedAt
FROM dbo.Customers
WHERE 1 = 1";

        var param = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql += @"
AND (
   (FirstName + ' ' + LastName) LIKE @Search
   OR Phone LIKE @Search
)";
            param.Add("@Search", "%" + search.Trim() + "%");
        }

        string orderBy = sort switch
        {
            "name_desc" => " ORDER BY FirstName + ' ' + LastName DESC",
            "newest" => " ORDER BY CreatedAt DESC",
            "oldest" => " ORDER BY CreatedAt ASC",
            "balance_desc" => " ORDER BY Balance DESC",
            "balance_asc" => " ORDER BY Balance ASC",
            _ => " ORDER BY FirstName + ' ' + LastName ASC"
        };

        sql += orderBy;

        return await conn.QueryAsync<CustomerRow>(sql, param);
    }

    public async Task<int> AddCustomer(CustomerCreateDto dto)
    {
        const string sql = @"
INSERT INTO dbo.Customers (FirstName, LastName, NationalId, Phone, [Address])
VALUES (@FirstName, @LastName, @NationalId, @Phone, @Address);
SELECT CAST(SCOPE_IDENTITY() AS INT);";

        using IDbConnection db = _db.CreateConnection();
        return await db.ExecuteScalarAsync<int>(sql, dto);
    }

    public async Task<(bool ok, string? error, int affected)> DeleteCustomer(int id)
    {
        using IDbConnection db = _db.CreateConnection();

        const string checkSql = @"SELECT COUNT(*) FROM dbo.sales_profit WHERE CustomerID = @Id;";
        var usageCount = await db.ExecuteScalarAsync<int>(checkSql, new { Id = id });

        if (usageCount > 0)
            return (false, "Bu müşteri satışlarda kullanıldığı için silinemez.", 0);

        const string deleteSql = @"DELETE FROM dbo.Customers WHERE CustomerID = @Id;";
        int affected = await db.ExecuteAsync(deleteSql, new { Id = id });

        if (affected == 0)
            return (false, "Müşteri bulunamadı.", 0);

        return (true, null, affected);
    }

    public async Task<(bool ok, string? error, int affected)> UpdateCustomer(int id, CustomerUpdateDto dto)
    {
        using IDbConnection db = _db.CreateConnection();

        // müşteri var mı?
        const string existsSql = @"SELECT COUNT(*) FROM dbo.Customers WHERE CustomerID = @Id;";
        var exists = await db.ExecuteScalarAsync<int>(existsSql, new { Id = id });

        if (exists == 0)
            return (false, "Müşteri bulunamadı.", 0);

        const string updateSql = @"
UPDATE dbo.Customers
SET FirstName = @FirstName,
    LastName  = @LastName,
    NationalId = @NationalId,
    Phone     = @Phone,
    [Address] = @Address
WHERE CustomerID = @Id;";

        int affected = await db.ExecuteAsync(updateSql, new
        {
            Id = id,
            dto.FirstName,
            dto.LastName,
            dto.NationalId,
            dto.Phone,
            dto.Address
        });

        return (true, null, affected);
    }

}
