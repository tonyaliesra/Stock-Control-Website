using Microsoft.AspNetCore.Mvc;
using StockApi.Repositories;
using StockApi.Models;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")] // /api/customers
public class CustomersController : ControllerBase
{
    private readonly CustomerRepository _repo;

    public CustomersController(CustomerRepository repo)
    {
        _repo = repo;
    }

    // GET /api/customers?search=&sort=
    [HttpGet]
    public async Task<IActionResult> Get([FromQuery] string? search, [FromQuery] string? sort)
    {
        var rows = await _repo.GetCustomers(search, sort);
        return Ok(rows);
    }

    // POST /api/customers
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CustomerCreateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.FirstName) || string.IsNullOrWhiteSpace(dto.LastName))
            return BadRequest("Ad ve Soyad zorunludur.");

        var id = await _repo.AddCustomer(dto);
        return Created($"/api/customers/{id}", new { id });
    }

    // DELETE /api/customers/{id}
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var (ok, error, affected) = await _repo.DeleteCustomer(id);

        if (!ok)
        {
            // satışlarda kullanılıyorsa 400, yoksa 404
            if (error == "Müşteri bulunamadı.") return NotFound(error);
            return BadRequest(error);
        }

        return Ok(new { affected });
    }

    // PUT /api/customers/{id}
    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, [FromBody] CustomerUpdateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.FirstName) || string.IsNullOrWhiteSpace(dto.LastName))
            return BadRequest("Ad ve Soyad zorunludur.");

        var (ok, error, affected) = await _repo.UpdateCustomer(id, dto);

        if (!ok)
        {
            if (error == "Müşteri bulunamadı.") return NotFound(error);
            return BadRequest(error);
        }

        return Ok(new { affected });
    }

}
