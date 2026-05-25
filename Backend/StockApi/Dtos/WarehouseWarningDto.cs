namespace StockApi.Dtos
{
    public class WarehouseWarningDto
    {
        public int WarehouseStockID { get; set; }
        public string WarehouseName { get; set; } = string.Empty;
        public string WarehouseCode { get; set; } = string.Empty;
        public string ProductName { get; set; } = string.Empty;
        public string ProductCode { get; set; } = string.Empty;
        public string Barcode { get; set; } = string.Empty;
        public decimal StockQty { get; set; }
    }
}