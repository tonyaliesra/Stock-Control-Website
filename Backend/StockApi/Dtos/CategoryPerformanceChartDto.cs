// rapor için kullanılacak dto
namespace StockApi.Dtos;

public class CategoryPerformanceChartDto
{
    public string CategoryName { get; set; } = string.Empty;
    public decimal TotalStockValue { get; set; }
}