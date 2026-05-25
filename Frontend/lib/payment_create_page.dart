import 'package:flutter/material.dart';
import 'api.dart';

class PaymentCreatePage extends StatefulWidget {
  final Map<String, dynamic>? payment; // edit için
  const PaymentCreatePage({super.key, this.payment});

  /// ✅ Popup gibi açmak için helper
  static Future<bool?> openSheet(
    BuildContext context, {
    Map<String, dynamic>? payment,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentCreateSheet(payment: payment),
    );
  }

  @override
  State<PaymentCreatePage> createState() => _PaymentCreatePageState();
}

class _PaymentCreatePageState extends State<PaymentCreatePage> {
  @override
  Widget build(BuildContext context) {
    // Eski route push kullanımın bozulmasın diye:
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.payment == null ? 'YENİ ÖDEME' : 'ÖDEME DÜZENLE'),
        backgroundColor: const Color(0xFF315A67),
      ),
      body: PaymentCreateBody(payment: widget.payment, asSheet: false),
    );
  }
}

/// ✅ Asıl modern popup widget
class PaymentCreateSheet extends StatelessWidget {
  final Map<String, dynamic>? payment;
  const PaymentCreateSheet({super.key, this.payment});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Container(
              margin: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4F5),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: PaymentCreateBody(payment: payment, asSheet: true),
            ),
          ),
        ),
      ),
    );
  }
}

enum PartyType { none, customer, supplier }

/// ✅ Form’u hem Sheet hem Page’de kullanıyoruz
class PaymentCreateBody extends StatefulWidget {
  final Map<String, dynamic>? payment;
  final bool asSheet;

  const PaymentCreateBody({super.key, this.payment, required this.asSheet});

  @override
  State<PaymentCreateBody> createState() => _PaymentCreateBodyState();
}

class _PaymentCreateBodyState extends State<PaymentCreateBody> {
  final _formKey = GlobalKey<FormState>();

  final _desc = TextEditingController();
  final _amount = TextEditingController();

  DateTime _date = DateTime.now();

  String _type = "Alınacak";
  String _method = "Nakit";

  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _suppliers = [];
  bool _loadingLists = true;

  int? _customerId;
  int? _supplierId;

  PartyType _partyType = PartyType.none;
  bool _saving = false;

  static const paymentTypes = ["Alınacak", "Verilecek"];
  static const methods = ["Nakit", "Kredi Kartı", "Havale/EFT", "Çek", "Diğer"];

  int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  bool get _isEdit => widget.payment != null;

  @override
  void initState() {
    super.initState();
    _loadLists();

    final p = widget.payment;
    if (p != null) {
      _desc.text = (p["description"] ?? p["Description"] ?? "").toString();
      _amount.text = (p["amount"] ?? p["Amount"] ?? "").toString();

      final iso = (p["paymentDate"] ?? p["PaymentDate"])?.toString();
      final d = iso != null ? DateTime.tryParse(iso) : null;
      if (d != null) _date = d;

      _type = (p["paymentType"] ?? p["PaymentType"] ?? _type).toString();
      _method = (p["paymentMethod"] ?? p["PaymentMethod"] ?? _method)
          .toString();

      _customerId = _asInt(p["customerId"] ?? p["CustomerId"]);
      _supplierId = _asInt(p["supplierId"] ?? p["SupplierId"]);

      if (_customerId != null) {
        _partyType = PartyType.customer;
      } else if (_supplierId != null) {
        _partyType = PartyType.supplier;
      } else {
        _partyType = PartyType.none;
      }
    }
  }

  Future<void> _loadLists() async {
    setState(() => _loadingLists = true);
    try {
      final c = await Api.fetchCustomers(search: null, sort: "name_asc");
      final s = await Api.fetchSuppliers(search: null, sort: "name_asc");
      if (!mounted) return;
      setState(() {
        _customers = c;
        _suppliers = s;
        _loadingLists = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingLists = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Liste yüklenemedi: $e")));
    }
  }

  @override
  void dispose() {
    _desc.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  double _parseAmount(String s) {
    final cleaned = s.trim().replaceAll(".", "").replaceAll(",", ".");
    return double.tryParse(cleaned) ?? 0;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    if (_customerId != null && _supplierId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Aynı anda hem müşteri hem tedarikçi seçemezsiniz."),
        ),
      );
      return;
    }

    final amt = _parseAmount(_amount.text);
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tutar 0'dan büyük olmalı.")),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final body = {
        "paymentDate": _date.toIso8601String(),
        "description": _desc.text.trim(),
        "paymentType": _type,
        "paymentMethod": _method,
        "amount": amt,
        "customerId": _customerId,
        "supplierId": _supplierId,
      };

      final p0 = widget.payment;
      if (p0 != null) {
        final id = _asInt(p0["id"] ?? p0["Id"])!;
        await Api.updatePayment(id, body);
      } else {
        await Api.createPayment(body);
      }

      if (!mounted) return;
      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit ? "Ödeme güncellendi." : "Ödeme eklendi."),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Hata: $msg")));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, "0");
    final mm = d.month.toString().padLeft(2, "0");
    final yy = d.year.toString();
    return "$dd.$mm.$yy";
  }

  String _customerLabel(Map<String, dynamic> c) {
    final first = (c["firstName"] ?? c["FirstName"] ?? "").toString();
    final last = (c["lastName"] ?? c["LastName"] ?? "").toString();
    return ("$first $last").trim();
  }

  int _customerIdOf(Map<String, dynamic> c) =>
      _asInt(c["customerID"] ?? c["CustomerID"]) ?? 0;

  String _supplierLabel(Map<String, dynamic> s) =>
      (s["name"] ?? s["Name"] ?? "").toString();

  int _supplierIdOf(Map<String, dynamic> s) =>
      _asInt(s["supplierID"] ?? s["SupplierID"]) ?? 0;

  @override
  Widget build(BuildContext context) {
    final isEdit = _isEdit;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEFF4F5), Color(0xFFD5E1E3)],
        ),
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ✅ Sheet top bar (handle + title + close)
            if (widget.asSheet)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 0),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          isEdit ? 'ÖDEME DÜZENLE' : 'YENİ ÖDEME',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context, false),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            Flexible(
              child: _loadingLists
                  ? const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      shrinkWrap: true,
                      children: [
                        // Header card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF315A67).withOpacity(0.22),
                                      const Color(0xFF6A8B96).withOpacity(0.16),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: Color(0xFF315A67),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  isEdit
                                      ? 'Ödemeyi güncelle'
                                      : 'Yeni ödeme ekle',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Taraf',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _partyChip(
                                      "Seçilmedi",
                                      PartyType.none,
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _partyChip(
                                      "Müşteri",
                                      PartyType.customer,
                                      Icons.person_outline,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _partyChip(
                                      "Tedarikçi",
                                      PartyType.supplier,
                                      Icons.local_shipping_outlined,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              if (_partyType == PartyType.customer)
                                _AutocompletePicker<Map<String, dynamic>>(
                                  label: "Müşteri Seç",
                                  hintText: "İsim soyisim yazın...",
                                  options: _customers,
                                  displayStringForOption: _customerLabel,
                                  initialId: _customerId,
                                  idOf: _customerIdOf,
                                  onPicked: (picked) {
                                    setState(
                                      () => _customerId = picked == null
                                          ? null
                                          : _customerIdOf(picked),
                                    );
                                  },
                                  onClear: () =>
                                      setState(() => _customerId = null),
                                  accent: const Color(0xFF315A67),
                                ),

                              if (_partyType == PartyType.supplier)
                                _AutocompletePicker<Map<String, dynamic>>(
                                  label: "Tedarikçi Seç",
                                  hintText: "Firma adı yazın...",
                                  options: _suppliers,
                                  displayStringForOption: _supplierLabel,
                                  initialId: _supplierId,
                                  idOf: _supplierIdOf,
                                  onPicked: (picked) {
                                    setState(
                                      () => _supplierId = picked == null
                                          ? null
                                          : _supplierIdOf(picked),
                                    );
                                  },
                                  onClear: () =>
                                      setState(() => _supplierId = null),
                                  accent: const Color(0xFF315A67),
                                ),

                              if (_partyType == PartyType.none)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.black12),
                                  ),
                                  child: Row(
                                    children: const [
                                      Icon(
                                        Icons.info_outline,
                                        color: Color(0xFF315A67),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          "İsterseniz müşteri veya tedarikçi seçebilirsiniz.",
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        _SectionCard(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _modernDropdown(
                                      label: "Ödeme Tipi",
                                      value: _type,
                                      items: paymentTypes,
                                      icon: Icons.swap_horiz_rounded,
                                      onChanged: (v) =>
                                          setState(() => _type = v ?? _type),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _modernDropdown(
                                      label: "Ödeme Türü",
                                      value: _method,
                                      items: methods,
                                      icon: Icons.credit_card_rounded,
                                      onChanged: (v) => setState(
                                        () => _method = v ?? _method,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _modernField(
                                      _amount,
                                      "Tutar",
                                      icon: Icons.payments_outlined,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      required: true,
                                      hint: "Örn: 1250,50",
                                      validator: (v) {
                                        final amt = _parseAmount(v ?? "");
                                        if (amt <= 0) return "Tutar zorunlu.";
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: _pickDate,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: Colors.black12,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_month_outlined,
                                              color: Color(0xFF315A67),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    "Ödeme Tarihi",
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black54,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    _fmtDate(_date),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _modernField(
                                _desc,
                                "Açıklama",
                                icon: Icons.notes_rounded,
                                maxLines: 3,
                                required: true,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? "Açıklama zorunlu."
                                    : null,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        SizedBox(
                          height: 54,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF315A67),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded),
                            label: Text(
                              isEdit ? "ÖDEMEYİ GÜNCELLE" : "ÖDEME EKLE",
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _partyChip(String text, PartyType v, IconData icon) {
    final selected = _partyType == v;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        setState(() {
          _partyType = v;
          if (v == PartyType.none) {
            _customerId = null;
            _supplierId = null;
          } else if (v == PartyType.customer) {
            _supplierId = null;
          } else if (v == PartyType.supplier) {
            _customerId = null;
          }
        });
      },
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withOpacity(0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF315A67) : Colors.transparent,
            width: 1.2,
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? const Color(0xFF315A67) : Colors.black45,
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: selected ? Colors.black : Colors.black54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modernDropdown({
    required String label,
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      items: items
          .map((x) => DropdownMenuItem(value: x, child: Text(x)))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF315A67)),
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _modernField(
    TextEditingController c,
    String label, {
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = false,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: (v) {
        if (validator != null) return validator(v);
        if (required && (v == null || v.trim().isEmpty))
          return "$label zorunludur.";
        return null;
      },
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF315A67)),
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AutocompletePicker<T extends Object> extends StatefulWidget {
  final String label;
  final String hintText;
  final List<T> options;
  final String Function(T) displayStringForOption;
  final int? initialId;
  final int Function(T) idOf;
  final ValueChanged<T?> onPicked;
  final VoidCallback onClear;
  final Color accent;

  const _AutocompletePicker({
    required this.label,
    required this.hintText,
    required this.options,
    required this.displayStringForOption,
    required this.initialId,
    required this.idOf,
    required this.onPicked,
    required this.onClear,
    required this.accent,
  });

  @override
  State<_AutocompletePicker<T>> createState() => _AutocompletePickerState<T>();
}

class _AutocompletePickerState<T extends Object>
    extends State<_AutocompletePicker<T>> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _initialText());
  }

  String _initialText() {
    final id = widget.initialId;
    if (id == null) return "";
    final match = widget.options.cast<T?>().firstWhere(
      (x) => x != null && widget.idOf(x) == id,
      orElse: () => null,
    );
    if (match == null) return "";
    return widget.displayStringForOption(match);
  }

  @override
  void didUpdateWidget(covariant _AutocompletePicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialId != widget.initialId ||
        oldWidget.options != widget.options) {
      _ctrl.text = _initialText();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Autocomplete<T>(
            displayStringForOption: widget.displayStringForOption,
            optionsBuilder: (text) {
              final q = text.text.trim().toLowerCase();
              if (q.isEmpty) return widget.options.take(20);
              return widget.options
                  .where(
                    (o) => widget
                        .displayStringForOption(o)
                        .toLowerCase()
                        .contains(q),
                  )
                  .take(50);
            },
            onSelected: (picked) {
              widget.onPicked(picked);
              _ctrl.text = widget.displayStringForOption(picked);
            },
            fieldViewBuilder: (context, controller, focusNode, onSubmit) {
              controller.value = _ctrl.value;
              controller.addListener(() => _ctrl.value = controller.value);

              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: widget.accent),
                  labelText: widget.label,
                  hintText: widget.hintText,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () {
            _ctrl.clear();
            widget.onClear();
          },
          tooltip: "Temizle",
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }
}
