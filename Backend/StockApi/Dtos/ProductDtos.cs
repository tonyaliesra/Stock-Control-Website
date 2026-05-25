namespace StockApi.Dtos;

public record ProductWarehouseRow(
    int WarehouseID,
    string WarehouseName,
    decimal StockQty
);

public record ProductRow(
    int ProductID,
    int CategoryID,
    string CategoryName,
    string Name,
    string? ProductCode,
    string? Unit,
    decimal? CostPrice,
    decimal? SalesPrice,
    string? Barcode,
    decimal? CriticalStock,
    string? Description,
    decimal StockQty,
    DateTime CreatedAt,
    List<ProductWarehouseRow> Warehouses
);

public record ProductWarehouseCreateDto(
    int WarehouseID,
    decimal StockQty
);

public record ProductCreateDto(
    int CategoryID,
    string Name,
    string? ProductCode,
    string? Unit,
    decimal? CostPrice,
    decimal? SalesPrice,
    string? Barcode,
    decimal? CriticalStock,
    string? Description,
    decimal StockQty,
    List<ProductWarehouseCreateDto> Warehouses
);

public record ProductUpdateDto(
    int CategoryID,
    string Name,
    string? ProductCode,
    string? Unit,
    decimal? CostPrice,
    decimal? SalesPrice,
    string? Barcode,
    decimal? CriticalStock,
    string? Description,
    decimal StockQty,
    List<ProductWarehouseCreateDto> Warehouses
);