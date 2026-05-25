using Microsoft.AspNetCore.Mvc;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class CategoriesController : ControllerBase
{
    private readonly CategoryRepository _repo;
    public CategoriesController(CategoryRepository repo) => _repo = repo;

    [HttpGet("summary")]
    public async Task<IActionResult> Summary()
    {
        var total = await _repo.GetTotalProductCountAsync();
        return Ok(new { totalProducts = total });
    }

    [HttpGet]
    public async Task<IActionResult> Get()
    {
        var rows = await _repo.GetCategoriesAsync();
        return Ok(rows);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CategoryCreateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.CategoryName))
            return BadRequest("Kategori adı zorunludur.");

        var id = await _repo.CreateAsync(dto);
        return Created($"/api/categories/{id}", new { id });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, [FromBody] CategoryUpdateDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.CategoryName))
            return BadRequest("Kategori adı zorunludur.");

        var affected = await _repo.UpdateAsync(id, dto);
        if (affected == 0) return NotFound();
        return Ok(new { affected });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var (ok, error, affected) = await _repo.DeleteAsync(id);
        if (!ok) return BadRequest(error);
        if (affected == 0) return NotFound();
        return Ok(new { affected });
    }

[HttpGet("{id:int}/subcategories")]
public async Task<IActionResult> GetSubCategories(int id)
{
    var rows = await _repo.GetSubCategoriesAsync(id);
    return Ok(rows);
}

[HttpGet("{id:int}/products")]
public async Task<IActionResult> GetProductsByCategory(int id)
{
    var rows = await _repo.GetProductsByCategoryAsync(id);
    return Ok(rows);
}
}