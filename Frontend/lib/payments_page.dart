import 'package:flutter/material.dart';
import 'api.dart';
import 'payment_create_page.dart';

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  int tab = 0; // 0=pending, 1=done
  bool loading = true;
  List<Map<String, dynamic>> items = [];
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final data = tab == 1
          ? await Api.fetchDonePayments()
          : await Api.fetchPendingPayments();

      if (!mounted) return;
      setState(() {
        items = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        items = [];
        error = e.toString();
      });
    }
  }

  Future<void> _openAdd() async {
    final ok = await PaymentCreatePage.openSheet(context);
    if (ok == true) _load();
  }

  String _fmtDate(String? iso) {
    if (iso == null || iso.isEmpty) return "-";
    final d = DateTime.tryParse(iso);
    if (d == null) return "-";
    final dd = d.day.toString().padLeft(2, "0");
    final mm = d.month.toString().padLeft(2, "0");
    final yy = d.year.toString();
    return "$dd.$mm.$yy";
  }

  String _fmtMoney(dynamic v) {
    final n = (v is num) ? v.toDouble() : double.tryParse(v.toString()) ?? 0;
    // basit TR format
    final s = n.toStringAsFixed(2).replaceAll(".", ",");
    return "$s TL";
  }

  Future<bool> _confirm(String title, String msg) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Hayır"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Evet"),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _markDone(int id) async {
    final ok = await _confirm(
      "Ödeme Onayı",
      "Ödeme yapıldı olarak işaretlenecektir.\nOnaylıyor musunuz?",
    );
    if (!ok) return;

    try {
      await Api.markPaymentDone(id);
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("İşaretleme hatası: $e")));
    }
  }

  Future<void> _undo(int id) async {
    final ok = await _confirm(
      "Geri Al",
      "Bu ödeme tekrar bekleyen ödemelere alınacaktır.\nOnaylıyor musunuz?",
    );
    if (!ok) return;

    try {
      await Api.undoPayment(id);
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Geri alma hatası: $e")));
    }
  }

  Future<void> _delete(int id) async {
    final ok = await _confirm("Sil", "Bu ödemeyi silmek istiyor musunuz?");
    if (!ok) return;

    try {
      await Api.deletePayment(id);
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Silme hatası: $e")));
    }
  }

  Future<void> _openEdit(Map<String, dynamic> payment) async {
    final ok = await PaymentCreatePage.openSheet(context, payment: payment);
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ödemeler"),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _openAdd),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4F5), Color(0xFFD5E1E3)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _segBtn("⏳  Bekleyen Ödemeler", 0),
                  const SizedBox(width: 10),
                  _segBtn("✅  Yapılan Ödemeler", 1),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : (error != null)
                  ? Center(
                      child: Text(
                        "Hata:\n$error",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    )
                  : items.isEmpty
                  ? const Center(child: Text("Kayıt bulunamadı"))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _paymentCard(items[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segBtn(String text, int v) {
    final selected = tab == v;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() => tab = v);
          _load();
        },
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.white.withOpacity(0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.black87 : Colors.transparent,
            ),
            boxShadow: const [
              BoxShadow(
                blurRadius: 10,
                offset: Offset(0, 3),
                color: Color(0x22000000),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.black : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }

  Widget _paymentCard(Map<String, dynamic> p) {
    final id = (p["id"] ?? p["Id"]) as int;

    final desc = (p["description"] ?? p["Description"] ?? "").toString();
    final type = (p["paymentType"] ?? p["PaymentType"] ?? "").toString();
    final method = (p["paymentMethod"] ?? p["PaymentMethod"] ?? "").toString();
    final amount = p["amount"] ?? p["Amount"];

    final dateIso = (p["paymentDate"] ?? p["PaymentDate"])?.toString();
    final dateText = _fmtDate(dateIso);

    final isDone = (p["isDone"] ?? p["IsDone"]) == true;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              blurRadius: 14,
              offset: Offset(0, 4),
              color: Color(0x22000000),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // üst satır: açıklama + tutar
              Row(
                children: [
                  Expanded(
                    child: Text(
                      desc.isEmpty ? "-" : desc,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _fmtMoney(amount),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // alt satır: durum noktası + tarih + badge + yöntem
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isDone ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(dateText, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F1FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(method, style: const TextStyle(color: Colors.black54)),
                ],
              ),

              const SizedBox(height: 12),

              // butonlar
              Row(
                children: [
                  // Düzenle (şimdilik kapalı, sonra ekleriz)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openEdit(p), // ✅ edit ekranını aç
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text("Düzenle"),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: tab == 0
                          ? () => _markDone(id)
                          : () => _undo(id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tab == 0
                            ? Colors.green
                            : Colors.orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(tab == 0 ? "✓ Ödendi" : "↩ Geri Al"),
                    ),
                  ),

                  const SizedBox(width: 10),

                  SizedBox(
                    height: 44,
                    width: 54,
                    child: ElevatedButton(
                      onPressed: () => _delete(id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE04B4B),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.delete),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
