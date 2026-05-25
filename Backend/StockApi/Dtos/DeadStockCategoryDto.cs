// rapor için
namespace StockApi.Dtos;

public class DeadStockCategoryDto
{
    public string CategoryName { get; set; } = string.Empty;
    public decimal DeadStockValue { get; set; }
}