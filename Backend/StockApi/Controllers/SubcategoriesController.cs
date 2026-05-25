using Microsoft.AspNetCore.Mvc;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class SubcategoriesController : ControllerBase
{
    private readonly CategoryRepository _repo;
    public SubcategoriesController(CategoryRepository repo) => _repo = repo;

    // GET /api/subcategories?categoryId=1
    [HttpGet]
    public async Task<IActionResult> Get([FromQuery] int categoryId)
    {
        if (categoryId <= 0) return BadRequest("categoryId zorunlu.");
        var rows = await _repo.GetSubCategoriesAsync(categoryId);
        return Ok(rows);
    }
}
