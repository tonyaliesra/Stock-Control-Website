namespace StockApi.Dtos;

public class ReportFilterDto
{
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public string? Category { get; set; }
    public string? PaymentMethod { get; set; }
    public string? PaymentType { get; set; }
    public int? CustomerId { get; set; }
    public int? SupplierId { get; set; }
    public string? Warehouse { get; set; }
    public int? WarehouseId { get; set; }
    public int? DeadStockDays { get; set; }
}