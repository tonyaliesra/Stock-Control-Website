namespace StockApi.Models;

public record SupplierRow(
    int SupplierID,
    string Name,
    string? Phone,
    string? Address,
    DateTime CreatedAt
);

public record SupplierCreateDto(
    string Name,
    string? Phone,
    string? Address
);
