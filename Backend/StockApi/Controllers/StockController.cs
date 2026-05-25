using Microsoft.AspNetCore.Mvc;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class StockController : ControllerBase
{
    private readonly StockRepository _repo;
    public StockController(StockRepository repo) => _repo = repo;

    [HttpGet("by-category")]
    public async Task<IActionResult> ByCategory([FromQuery] string metric)
    {
        try
        {
            var rows = await _repo.GetStockByCategoryAsync(metric);
            return Ok(rows);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(ex.Message);
        }
    }

    [HttpGet("critical-products")]
    public async Task<IActionResult> CriticalProducts()
    {
        var rows = await _repo.GetCriticalProductsAsync();
        return Ok(rows);
    }

    [HttpGet("warehouse-stocks")]
    public async Task<IActionResult> WarehouseStocks(
        [FromQuery] string? search,
        [FromQuery] string? warehouse,
        [FromQuery] string? status,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 100
    )
    {
        var rows = await _repo.GetWarehouseStocksAsync(search, warehouse, status, page, pageSize);
        return Ok(rows);
    }

    [HttpGet("warehouse-summary")]
    public async Task<IActionResult> WarehouseSummary(
        [FromQuery] string? search,
        [FromQuery] string? warehouse,
        [FromQuery] string? status
    )
    {
        var row = await _repo.GetWarehouseSummaryAsync(search, warehouse, status);
        return Ok(row);
    }

            [HttpGet("warehouses")]
            public async Task<IActionResult> Warehouses()
            {
                var rows = await _repo.GetWarehousesAsync();
                return Ok(rows);
            }

    [HttpPost("warehouses")]
    public async Task<IActionResult> CreateWarehouse([FromBody] CreateWarehouseRequest request)
    {
        if (request is null)
            return BadRequest("İstek boş olamaz.");

        if (string.IsNullOrWhiteSpace(request.WarehouseName))
            return BadRequest("Depo adı zorunludur.");

        if (string.IsNullOrWhiteSpace(request.WarehouseCode))
            return BadRequest("Depo kodu zorunludur.");

        try
        {
            var id = await _repo.AddWarehouseAsync(
                request.WarehouseName.Trim(),
                request.WarehouseCode.Trim(),
                string.IsNullOrWhiteSpace(request.Address) ? null : request.Address.Trim()
            );

            return StatusCode(201, new
            {
                warehouseId = id,
                warehouseName = request.WarehouseName,
                warehouseCode = request.WarehouseCode,
                address = request.Address
            });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(ex.Message);
        }
        catch (Exception ex)
        {
            return StatusCode(500, $"Depo eklenirken hata oluştu: {ex.Message}");
        }
    }

    public record CreateWarehouseRequest(
    string WarehouseName,
    string WarehouseCode,
    string? Address,
    string? Description
);
}