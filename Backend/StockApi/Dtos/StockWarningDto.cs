namespace StockApi.Dtos
{
    public class StockWarningDto
    {
        public int ProductID { get; set; }
        public string Name { get; set; } = string.Empty;
        public string ProductCode { get; set; } = string.Empty;
        public string Barcode { get; set; } = string.Empty;
        public decimal StockQty { get; set; }
    }
}