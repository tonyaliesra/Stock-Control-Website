using Microsoft.AspNetCore.Mvc;
using StockApi.Dtos;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/reports")]
public class ReportsController : ControllerBase
{
    private readonly IReportRepository _repo;

    public ReportsController(IReportRepository repo)
    {
        _repo = repo;
    }

    [HttpGet("kpis")]
    public async Task<IActionResult> GetKpis([FromQuery] ReportFilterDto filter)
    {
        var row = await _repo.GetKpisAsync(filter);
        return Ok(row);
    }

    [HttpGet("performance")]
    public async Task<IActionResult> GetPerformance([FromQuery] ReportFilterDto filter)
    {
        var data = await _repo.GetReportPerformanceAsync(filter);
        return Ok(data);
    }

    [HttpGet("top-products")]
    public async Task<IActionResult> GetTopProducts([FromQuery] ReportFilterDto filter)
    {
        var data = await _repo.GetTopValuableProductsAsync(filter);
        return Ok(data);
    }

    [HttpGet("filter-options/payment-methods")]
    public async Task<IActionResult> GetPaymentMethods()
    {
        var data = await _repo.GetPaymentMethodsAsync();
        return Ok(data);
    }

    [HttpGet("filter-options/payment-types")]
    public async Task<IActionResult> GetPaymentTypes()
    {
        var data = await _repo.GetPaymentTypesAsync();
        return Ok(data);
    }

    [HttpGet("filter-options/customers")]
    public async Task<IActionResult> GetCustomers()
    {
        var data = await _repo.GetCustomersAsync();
        return Ok(data);
    }

    [HttpGet("filter-options/suppliers")]
    public async Task<IActionResult> GetSuppliers()
    {
        var data = await _repo.GetSuppliersAsync();
        return Ok(data);
    }

    [HttpGet("filter-options/warehouses")]
public async Task<IActionResult> GetWarehouses()
{
    var data = await _repo.GetWarehousesAsync();
    return Ok(data);
}

[HttpGet("warehouse-stock")]
public async Task<IActionResult> GetWarehouseStock([FromQuery] ReportFilterDto filter)
{
    var data = await _repo.GetStockByWarehouseAsync(filter);
    return Ok(data);
}

[HttpGet("category-performance")]
public async Task<IActionResult> GetCategoryPerformance([FromQuery] ReportFilterDto filter)
{
    var data = await _repo.GetCategoryPerformanceAsync(filter);
    return Ok(data);
}

[HttpGet("filter-options/categories")]
public async Task<IActionResult> GetCategories()
{
    var data = await _repo.GetCategoriesAsync();
    return Ok(data);
}

[HttpGet("sales-trend")]
public async Task<IActionResult> GetSalesTrend([FromQuery] ReportFilterDto filter, [FromQuery] string period = "monthly")
{
    var data = await _repo.GetSalesTrendAsync(filter, period);
    return Ok(data);
}

[HttpGet("dead-stock-by-category")]
public async Task<IActionResult> GetDeadStockByCategory([FromQuery] ReportFilterDto filter)
{
    var data = await _repo.GetDeadStockByCategoryAsync(filter);
    return Ok(data);
}
}