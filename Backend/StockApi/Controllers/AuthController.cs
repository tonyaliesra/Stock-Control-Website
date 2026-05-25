using System.Data;
using Dapper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace StockApi.Controllers;

[ApiController]
[Route("api")]
public class AuthController : ControllerBase
{
    private readonly IConfiguration _cfg;

    public AuthController(IConfiguration cfg)
    {
        _cfg = cfg;
    }

    private IDbConnection Db()
    {
        var cs = _cfg.GetConnectionString("Sql")
            ?? throw new InvalidOperationException("ConnectionStrings:Sql bulunamadı.");
        return new SqlConnection(cs);
    }

    public record LoginDto(string Email, string Password);

    public record LoginUserRow(
        int UserID,
        string Email,
        string UserName,
        string? BusinessName,
        string Password
    );

    // POST /api/login
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginDto dto)
    {
        using var db = Db();

        const string sql = @"
            SELECT TOP 1
                UserID,
                Email,
                UserName,
                BusinessName,
                Password
            FROM dbo.Users
            WHERE Email = @Email";

        var user = await db.QueryFirstOrDefaultAsync<LoginUserRow>(sql, new { dto.Email });

        if (user is null)
            return Unauthorized();

        bool ok = BCrypt.Net.BCrypt.Verify(dto.Password, user.Password);
        if (!ok)
            return Unauthorized();

        return Ok(new
        {
            userId = user.UserID,
            email = user.Email,
            userName = user.UserName,
            businessName = user.BusinessName
        });
    }
}
