namespace StockApi.Dtos
{
    public class WarehouseStockDto
    {
        public int WarehouseID { get; set; }
        public string WarehouseName { get; set; } = string.Empty;
        public string WarehouseCode { get; set; } = string.Empty;

        public int ProductID { get; set; }
        public string ProductCode { get; set; } = string.Empty;
        public string ProductName { get; set; } = string.Empty;

        public string CategoryName { get; set; } = string.Empty;
        public string? Unit { get; set; }

        public decimal StockQty { get; set; }
        public decimal? ProductToplamStok { get; set; }
        public decimal? CriticalStock { get; set; }
        
        public string Durum { get; set; } = string.Empty;
    }
}