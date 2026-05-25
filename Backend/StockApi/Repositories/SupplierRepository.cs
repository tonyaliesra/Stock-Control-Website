using System.Data;
using Dapper;
using StockApi.Data;
using StockApi.Models;

namespace StockApi.Repositories;

public class SupplierRepository
{
    private readonly Db _db;

    public SupplierRepository(Db db)
    {
        _db = db;
    }

    public async Task<IEnumerable<SupplierRow>> GetSuppliers(string? search, string? sort)
    {
        using IDbConnection conn = _db.CreateConnection();

        var sql = @"
SELECT SupplierID, Name, Phone, [Address], CreatedAt
FROM dbo.Suppliers
WHERE 1 = 1";

        var param = new DynamicParameters();

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql += @" AND (Name LIKE @Search OR Phone LIKE @Search)";
            param.Add("@Search", "%" + search.Trim() + "%");
        }

        string orderBy = sort switch
        {
            "name_desc" => " ORDER BY Name DESC",
            "newest" => " ORDER BY CreatedAt DESC",
            "oldest" => " ORDER BY CreatedAt ASC",
            _ => " ORDER BY Name ASC"
        };

        sql += orderBy;

        return await conn.QueryAsync<SupplierRow>(sql, param);
    }

    public async Task<int> AddSupplier(SupplierCreateDto dto)
    {
        const string sql = @"
INSERT INTO dbo.Suppliers (Name, Phone, [Address])
VALUES (@Name, @Phone, @Address);
SELECT CAST(SCOPE_IDENTITY() AS INT);";

        using IDbConnection db = _db.CreateConnection();
        return await db.ExecuteScalarAsync<int>(sql, dto);
    }
    public async Task<int> UpdateSupplier(int id, SupplierCreateDto dto)
    {
        const string sql = @"
        UPDATE dbo.Suppliers
        SET Name = @Name,
            Phone = @Phone,
            [Address] = @Address
        WHERE SupplierID = @Id;";

        using IDbConnection db = _db.CreateConnection();
        return await db.ExecuteAsync(sql, new
        {
            Id = id,
            Name = dto.Name,
            Phone = dto.Phone,
            Address = dto.Address
        });
    }
    public async Task<int> DeleteSupplier(int id)
    {
        const string sql = @"DELETE FROM dbo.Suppliers WHERE SupplierID = @Id;";
        using IDbConnection db = _db.CreateConnection();
        return await db.ExecuteAsync(sql, new { Id = id });
    }
}
