using Microsoft.AspNetCore.Mvc;
using StockApi.Models;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")] // /api/suppliers
public class SuppliersController : ControllerBase
{
    private readonly SupplierRepository _repo;

    public SuppliersController(SupplierRepository repo)
    {
        _repo = repo;
    }

    // GET /api/suppliers?search=&sort=
    [HttpGet]
    public async Task<IActionResult> Get([FromQuery] string? search, [FromQuery] string? sort)
    {
        var rows = await _repo.GetSuppliers(search, sort);
        return Ok(rows);
    }

    // POST /api/suppliers
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] SupplierCreateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Name))
            return BadRequest("Tedarikçi adı zorunludur.");

        var id = await _repo.AddSupplier(dto);
        return Created($"/api/suppliers/{id}", new { id });
    }
    // PUT /api/suppliers/{id}
    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, [FromBody] SupplierCreateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Name))
            return BadRequest("Tedarikçi adı zorunludur.");

        var affected = await _repo.UpdateSupplier(id, dto);
        if (affected == 0) return NotFound("Tedarikçi bulunamadı");

        return Ok(new { affected });
    }
    // DELETE /api/suppliers/{id}
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var affected = await _repo.DeleteSupplier(id);
        if (affected == 0) return NotFound("Tedarikçi bulunamadı");
        return Ok(new { affected });
    }
}
