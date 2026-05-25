using StockApi.Dtos;

namespace StockApi.Repositories
{
    public interface IWarningRepository
    {
        Task<int> GetPaymentWarningCountAsync();
        Task<IEnumerable<PaymentWarningDto>> GetPaymentWarningsAsync();

        Task<int> GetZeroStockWarningCountAsync();
        Task<IEnumerable<StockWarningDto>> GetZeroStockWarningsAsync();

        Task<int> GetWarehouseWarningCountAsync();
        Task<IEnumerable<WarehouseWarningDto>> GetWarehouseWarningsAsync();
    }
}