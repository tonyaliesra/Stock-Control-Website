using Microsoft.AspNetCore.Mvc;
using StockApi.Repositories;
using StockApi.Dtos;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ProductsController : ControllerBase
{
    private readonly ProductRepository _repo;
    public ProductsController(ProductRepository repo) => _repo = repo;

    // GET /api/products
    [HttpGet]
    public async Task<IActionResult> Get(
        [FromQuery] string? search,
        [FromQuery] int? categoryId,
        [FromQuery] string? sort)
    {
        var rows = await _repo.GetProductsAsync(search, categoryId, sort);
        return Ok(rows);
    }

    // GET /api/products/{id}
[HttpGet("{id:int}")]
public async Task<IActionResult> GetById(int id)
{
    var product = await _repo.GetProductByIdAsync(id);

    if (product == null)
        return NotFound();

    return Ok(product);
}

    // POST /api/products
    [HttpPost]
        public async Task<IActionResult> Create([FromBody] ProductCreateDto dto)
        {
            if (string.IsNullOrWhiteSpace(dto.Name))
                return BadRequest("Ürün adı zorunludur.");

            if (dto.CategoryID <= 0)
                return BadRequest("Geçerli bir kategori seçmelisiniz.");

            if (dto.Warehouses == null || !dto.Warehouses.Any())
                return BadRequest("En az bir depo seçmelisiniz.");

            var id = await _repo.CreateAsync(dto);
            return Created($"/api/products/{id}", new { id });
        }

    // PUT /api/products/{id}
    [HttpPut("{id:int}")]
        public async Task<IActionResult> Update(int id, [FromBody] ProductUpdateDto dto)
        {
            if (string.IsNullOrWhiteSpace(dto.Name))
                return BadRequest("Ürün adı zorunludur.");

            if (dto.CategoryID <= 0)
                return BadRequest("Geçerli bir kategori seçmelisiniz.");

            if (dto.Warehouses == null || !dto.Warehouses.Any())
                return BadRequest("En az bir depo seçmelisiniz.");

            var affected = await _repo.UpdateAsync(id, dto);
            if (affected == 0) return NotFound();

            return Ok(new { affected });
        }

    // DELETE /api/products/{id}
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var (ok, error, affected) = await _repo.DeleteAsync(id);

        if (!ok && error == "NOT_FOUND") return NotFound();
        if (!ok) return BadRequest(error);

        return Ok(new { affected });
    }
}
