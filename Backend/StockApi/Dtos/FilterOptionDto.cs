//raporlar ksımında kullanılacak filtreleme seçeneklerini tutan dto
namespace StockApi.Dtos;

public class FilterOptionDto
{
    public string Value { get; set; } = string.Empty;
    public string Label { get; set; } = string.Empty;
}