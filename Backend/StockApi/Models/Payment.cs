namespace StockApi.Models;

public class Payment
{
    public int Id { get; set; }
    public DateTime PaymentDate { get; set; }
    public string? Description { get; set; }

    public string? PaymentType { get; set; }     // "Alınacak" / "Verilecek"
    public string? PaymentMethod { get; set; }   // "Nakit" / "Kredi Kartı" / ...

    public decimal Amount { get; set; }

    public bool IsDone { get; set; }             // pending=false, done=true

    // ✅ yeni (opsiyonel)
    public int? CustomerId { get; set; }
    public int? SupplierId { get; set; }
}
