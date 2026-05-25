
using System.Globalization;
using Microsoft.AspNetCore.Mvc;
using StockApi.Dtos;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class SalesController : ControllerBase
{
    private readonly SalesRepository _repo;

    public SalesController(SalesRepository repo)
    {
        _repo = repo;
    }

    // GET /api/sales
    [HttpGet]
    public async Task<IActionResult> Get()
    {
        var rows = await _repo.GetLatestSales();
        return Ok(rows);
    }

    // GET /api/sales/by-date?date=2017-09-15
    [HttpGet("by-date")]
    public async Task<IActionResult> ByDate([FromQuery] string date)
    {
        if (!DateTime.TryParseExact(
                date,
                "yyyy-MM-dd",
                CultureInfo.InvariantCulture,
                DateTimeStyles.None,
                out var dt))
        {
            return BadRequest("Tarih formatı yyyy-MM-dd olmalı.");
        }

        var rows = await _repo.GetSalesByDate(dt);
        return Ok(rows);
    }

    // POST /api/sales
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] SalesCreateDto dto)
    {
        if (dto.CategoryID <= 0)
            return BadRequest("Geçerli bir kategori seçmelisiniz.");

        var affected = await _repo.CreateSale(dto);
        return Ok(new { affected });
    }

    // PUT /api/sales/{orderId}
[HttpPut("{orderId}")]
public async Task<IActionResult> Update(string orderId, [FromBody] SalesUpdateDto dto)
{
    if (string.IsNullOrWhiteSpace(orderId))
        return BadRequest("Sipariş numarası zorunludur.");

    if (dto.CategoryID <= 0)
        return BadRequest("Geçerli bir kategori seçmelisiniz.");

    if (dto.ProductID <= 0)
        return BadRequest("Geçerli bir ürün seçmelisiniz.");

    if (dto.OrderQty <= 0)
        return BadRequest("Sipariş miktarı 0'dan büyük olmalıdır.");

    var affected = await _repo.UpdateSale(orderId, dto);

    if (affected == 0)
        return NotFound("Sipariş bulunamadı.");

    return Ok(new { affected });
}

[HttpDelete("{orderId}")]
public async Task<IActionResult> Cancel(string orderId)
{
    if (string.IsNullOrWhiteSpace(orderId))
        return BadRequest("Sipariş numarası zorunludur.");

    var affected = await _repo.CancelSale(orderId);

    if (affected == 0)
        return NotFound("Sipariş bulunamadı.");

    return Ok(new { affected });
}
}

