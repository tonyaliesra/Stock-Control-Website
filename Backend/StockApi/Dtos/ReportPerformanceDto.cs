namespace StockApi.Dtos
{
    public class ReportPerformanceDto
    {
        public decimal InventoryTurnoverRatio { get; set; }
        public decimal DaysOfInventory { get; set; }
        public decimal StockToSalesRatio { get; set; }

        public decimal CurrentInventoryValue { get; set; }
        public decimal TotalCostOfSales { get; set; }
        public decimal TotalSalesValue { get; set; }
    }
}