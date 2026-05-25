using Microsoft.Data.SqlClient;

namespace StockApi.Data;

public class Db
{
    private readonly IConfiguration _cfg;

    public Db(IConfiguration cfg)
    {
        _cfg = cfg;
    }

    public SqlConnection CreateConnection()
    {
        var cs = _cfg.GetConnectionString("Sql")
            ?? throw new InvalidOperationException("ConnectionStrings:Sql bulunamadı.");
        return new SqlConnection(cs);
    }
}
