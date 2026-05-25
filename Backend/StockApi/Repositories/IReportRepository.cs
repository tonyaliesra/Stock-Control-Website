using StockApi.Dtos;

namespace StockApi.Repositories;

public interface IReportRepository
{
    Task<ReportKpiRow> GetKpisAsync(ReportFilterDto filter);
    Task<ReportPerformanceDto> GetReportPerformanceAsync(ReportFilterDto filter);
    Task<IEnumerable<TopValuableProductDto>> GetTopValuableProductsAsync(ReportFilterDto filter);
    Task<IEnumerable<WarehouseStockChartDto>> GetStockByWarehouseAsync(ReportFilterDto filter);
    Task<IEnumerable<CategoryPerformanceChartDto>> GetCategoryPerformanceAsync(ReportFilterDto filter);
    Task<IEnumerable<SalesTrendPointDto>> GetSalesTrendAsync(ReportFilterDto filter, string period);
    Task<IEnumerable<DeadStockCategoryDto>> GetDeadStockByCategoryAsync(ReportFilterDto filter);

    Task<List<FilterOptionDto>> GetPaymentMethodsAsync();
    Task<List<FilterOptionDto>> GetPaymentTypesAsync();
    Task<List<IdNameOptionDto>> GetCustomersAsync();
    Task<List<IdNameOptionDto>> GetSuppliersAsync();
    Task<List<IdNameOptionDto>> GetWarehousesAsync();
    Task<List<IdNameOptionDto>> GetCategoriesAsync();
}