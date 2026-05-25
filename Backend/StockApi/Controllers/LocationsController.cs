using Dapper;
using Microsoft.AspNetCore.Mvc;
using StockApi.Data;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class LocationsController : ControllerBase
{
    private readonly Db _db;

    public LocationsController(Db db)
    {
        _db = db;
    }

    // GET /api/locations/countries?q=tur
    [HttpGet("countries")]
    public async Task<IActionResult> Countries([FromQuery] string? q, CancellationToken ct)
    {
        using var conn = _db.CreateConnection();

        var sql = @"
            SELECT DISTINCT LTRIM(RTRIM(s.Country)) AS Country
            FROM dbo.sales_profit s
            WHERE s.Country IS NOT NULL AND LTRIM(RTRIM(s.Country)) <> ''
        ";

        object param = new { };

        if (!string.IsNullOrWhiteSpace(q))
        {
            sql += " AND s.Country LIKE @Q ";
            param = new { Q = "%" + q.Trim() + "%" };
        }

        sql += " ORDER BY Country;";

        var rows = await conn.QueryAsync<string>(
            new CommandDefinition(sql, param, cancellationToken: ct)
        );

        // ekstra temizlik
        var list = rows
            .Where(x => !string.IsNullOrWhiteSpace(x))
            .Select(x => x.Trim())
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();

        return Ok(list); // List<string>
    }

    // GET /api/locations/cities?country=Turkey&search=ist
    [HttpGet("cities")]
    public async Task<IActionResult> Cities(
        [FromQuery] string country,
        [FromQuery] string? search,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(country))
            return BadRequest("country parametresi zorunlu.");

        using var conn = _db.CreateConnection();

        var sql = @"
            SELECT DISTINCT
              LTRIM(RTRIM(s.City)) AS City,
              LTRIM(RTRIM(s.Region)) AS Region
            FROM dbo.sales_profit s
            WHERE LTRIM(RTRIM(s.Country)) = LTRIM(RTRIM(@Country))
              AND s.City IS NOT NULL AND LTRIM(RTRIM(s.City)) <> ''
        ";

        var param = new
        {
            Country = country.Trim(),
            Search = "%" + (search ?? "").Trim() + "%"
        };

        if (!string.IsNullOrWhiteSpace(search))
        {
            sql += " AND s.City LIKE @Search ";
        }

        sql += " ORDER BY City;";

        var rows = await conn.QueryAsync(
            new CommandDefinition(sql, param, cancellationToken: ct)
        );

        var list = rows.Select(r => new
        {
            city = (string?)r.City ?? "",
            region = (string?)r.Region ?? ""
        }).ToList();

        return Ok(list);
    }
}
