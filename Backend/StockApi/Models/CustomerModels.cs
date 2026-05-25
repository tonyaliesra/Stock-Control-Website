namespace StockApi.Models;

public record CustomerRow(
    int CustomerID,
    string FirstName,
    string LastName,
    string? NationalId,
    string? Phone,
    string? Address,
    decimal Balance,
    DateTime CreatedAt
);

public record CustomerCreateDto(
    string FirstName,
    string LastName,
    string? NationalId,
    string? Phone,
    string? Address
);

// ✅ EKLE BUNU
public record CustomerUpdateDto(
    string FirstName,
    string LastName,
    string? NationalId,
    string? Phone,
    string? Address
);
