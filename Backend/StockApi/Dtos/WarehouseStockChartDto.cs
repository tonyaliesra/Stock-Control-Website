// raporda her bir depo için toplam stok miktarını göstermek istiyoruz. Bu DTO, depo adı ve toplam stok miktarını içerecek şekilde tasarlanmıştır.
namespace StockApi.Dtos;

public class WarehouseStockChartDto
{
    public string WarehouseName { get; set; } = string.Empty;
    public decimal TotalStock { get; set; }
}