// ürünler kısmında ürünün hangi depolarda olduğunu göstermek için kullanılan DTO
namespace StockApi.Dtos;

public record WarehouseLookupRow(
    int WarehouseID,
    string WarehouseName
);