namespace StockApi.Dtos
{
    public class TopValuableProductDto
    {
        public int ProductId { get; set; }
        public string ProductName { get; set; } = string.Empty;
        public decimal StockQty { get; set; }
        public decimal CostPrice { get; set; }
        public decimal StockValue { get; set; }
    }
}