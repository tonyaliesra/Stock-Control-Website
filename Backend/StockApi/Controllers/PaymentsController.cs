using Microsoft.AspNetCore.Mvc;
using StockApi.Models;
using StockApi.Repositories;

namespace StockApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class PaymentsController : ControllerBase
{
    private readonly PaymentsRepository _repo;

    public PaymentsController(PaymentsRepository repo)
    {
        _repo = repo;
    }

    // --------------------------------------------------
    // GET /api/payments/pending
    // --------------------------------------------------
    [HttpGet("pending")]
    public async Task<IActionResult> Pending()
        => Ok(await _repo.GetByStatus(false));

    // --------------------------------------------------
    // GET /api/payments/done
    // --------------------------------------------------
    [HttpGet("done")]
    public async Task<IActionResult> Done()
        => Ok(await _repo.GetByStatus(true));

    // --------------------------------------------------
    // POST /api/payments
    // ✅ yeni ödeme her zaman PENDING girer (is_done=0)
    // --------------------------------------------------
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] Payment p)
    {
        if (p == null) return BadRequest("Geçersiz veri.");
        if (string.IsNullOrWhiteSpace(p.Description)) return BadRequest("Açıklama zorunludur.");
        if (p.Amount <= 0) return BadRequest("Tutar 0'dan büyük olmalıdır.");
        if (string.IsNullOrWhiteSpace(p.PaymentType)) return BadRequest("Ödeme tipi zorunludur.");
        if (string.IsNullOrWhiteSpace(p.PaymentMethod)) return BadRequest("Ödeme türü zorunludur.");

        // aynı anda hem müşteri hem tedarikçi olmasın
        if (p.CustomerId.HasValue && p.SupplierId.HasValue)
            return BadRequest("Aynı anda hem müşteri hem tedarikçi seçilemez.");

        if (p.PaymentDate == default) p.PaymentDate = DateTime.Now;

        // ✅ kesin pending
        p.IsDone = false;

        var newId = await _repo.CreatePending(p);
        return Ok(new { message = "Ödeme kaydedildi.", id = newId });
    }

    // --------------------------------------------------
    // PUT /api/payments/{id}
    // ✅ DÜZENLEME
    // --------------------------------------------------
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(int id, [FromBody] Payment p)
    {
        if (p == null) return BadRequest("Geçersiz veri.");
        if (string.IsNullOrWhiteSpace(p.Description)) return BadRequest("Açıklama zorunludur.");
        if (p.Amount <= 0) return BadRequest("Tutar 0'dan büyük olmalıdır.");
        if (string.IsNullOrWhiteSpace(p.PaymentType)) return BadRequest("Ödeme tipi zorunludur.");
        if (string.IsNullOrWhiteSpace(p.PaymentMethod)) return BadRequest("Ödeme türü zorunludur.");

        if (p.CustomerId.HasValue && p.SupplierId.HasValue)
            return BadRequest("Aynı anda hem müşteri hem tedarikçi seçilemez.");

        if (p.PaymentDate == default) p.PaymentDate = DateTime.Now;

        var affected = await _repo.Update(id, p);
        if (affected == 0) return NotFound("Ödeme bulunamadı.");

        return Ok(new { message = "Ödeme güncellendi.", affected });
    }

    // --------------------------------------------------
    // PUT /api/payments/{id}/done
    // --------------------------------------------------
    [HttpPut("{id}/done")]
    public async Task<IActionResult> MarkDone(int id)
    {
        var affected = await _repo.MarkDone(id);
        if (affected == 0) return NotFound("Ödeme bulunamadı.");
        return Ok(new { message = "Ödeme yapılan olarak işaretlendi.", affected });
    }

    // --------------------------------------------------
    // PUT /api/payments/{id}/undo
    // --------------------------------------------------
    [HttpPut("{id}/undo")]
    public async Task<IActionResult> Undo(int id)
    {
        var affected = await _repo.MarkPending(id);
        if (affected == 0) return NotFound("Ödeme bulunamadı.");
        return Ok(new { message = "Ödeme bekleyene alındı.", affected });
    }

    // --------------------------------------------------
    // DELETE /api/payments/{id}
    // --------------------------------------------------
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(int id)
    {
        var affected = await _repo.Delete(id);
        if (affected == 0) return NotFound("Ödeme bulunamadı.");
        return Ok(new { message = "Ödeme silindi.", affected });
    }
}
