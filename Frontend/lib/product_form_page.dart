import 'package:flutter/material.dart';
import 'api.dart';


class ProductFormPage extends StatefulWidget {
  final Map<String, dynamic>? existing;

  /// Eskisi gibi sayfa olarak açmak istersen yine çalışır.
  const ProductFormPage({super.key, this.existing});

  /// ✅ Popup gibi açmak için helper (bunu ProductsPage’den çağıracağız)
  static Future<bool?> openSheet(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProductFormSheet(existing: existing),
    );
  }

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  @override
  Widget build(BuildContext context) {
    // Eski route push kullanımın bozulmasın diye:
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'YENİ ÜRÜN' : 'ÜRÜN DÜZENLE'),
        backgroundColor: const Color(0xFF315A67),
      ),
      body: ProductFormBody(existing: widget.existing, asSheet: false),
    );
  }
}

/// ✅ Asıl modern popup widget
class ProductFormSheet extends StatelessWidget {
  final Map<String, dynamic>? existing;
  const ProductFormSheet({super.key, this.existing});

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
              child: ProductFormBody(existing: existing, asSheet: true),
            ),
          ),
        ),
      ),
    );
  }
}

/// ✅ Form’u hem Sheet hem Page’de kullanıyoruz
class ProductFormBody extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final bool asSheet; // sheet ise üstte close bar göster

  const ProductFormBody({super.key, this.existing, required this.asSheet});

  @override
  State<ProductFormBody> createState() => _ProductFormBodyState();
}

class _ProductFormBodyState extends State<ProductFormBody> {
  final _formKey = GlobalKey<FormState>();

  int? _productId;
  int? _categoryId;
  String _categoryName = 'Kategori Seçiniz';

  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _unitController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _salesPriceController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _criticalStockController = TextEditingController();
  final _descController = TextEditingController();
  

  List<Map<String, dynamic>> _categories = [];
  bool _loadingCats = false;
  String? _catError;

  bool _saving = false;
  List<Map<String, dynamic>> _warehouses = [];
  bool _loadingWarehouses = false;
  String? _warehouseError;

  List<Map<String, dynamic>> _selectedWarehouses = [];
  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _productId = (ex['productID'] as num).toInt();
      _categoryId = (ex['categoryID'] as num).toInt();
      _categoryName = (ex['categoryName'] ?? 'Kategori Seçiniz').toString();

      _nameController.text = (ex['name'] ?? '').toString();
      _codeController.text = (ex['productCode'] ?? '').toString();
      _unitController.text = (ex['unit'] ?? '').toString();
      _costPriceController.text = (ex['costPrice'] ?? '').toString();
      _salesPriceController.text = (ex['salesPrice'] ?? '').toString();
      _barcodeController.text = (ex['barcode'] ?? '').toString();
      _criticalStockController.text = (ex['criticalStock'] ?? '').toString();
      _descController.text = (ex['description'] ?? '').toString();
      final existingWarehouses = (ex['warehouses'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    _selectedWarehouses = existingWarehouses.map((w) {
      return {
        'warehouseID': w['warehouseID'],
        'warehouseName': (w['warehouseName'] ?? '').toString(),
        'stockQtyController': TextEditingController(
          text: (w['stockQty'] ?? 0).toString(),
        ),
      };
    }).toList();
    }
    _loadCategories();
    _loadWarehouses();

  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _unitController.dispose();
    _costPriceController.dispose();
    _salesPriceController.dispose();
    _barcodeController.dispose();
    _criticalStockController.dispose();
    _descController.dispose();
    for (final w in _selectedWarehouses) {
    final c = w['stockQtyController'];
    if (c is TextEditingController) {
      c.dispose();
    }
  }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loadingCats = true;
      _catError = null;
    });
    try {
      final rows = await Api.fetchCategories();
      if (!mounted) return;
      setState(() => _categories = rows);
    } catch (e) {
      if (!mounted) return;
      setState(() => _catError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingCats = false);
    }
  }
Future<void> _loadWarehouses() async {
  setState(() {
    _loadingWarehouses = true;
    _warehouseError = null;
  });

  try {
    final rows = await Api.fetchWarehouses();
    if (!mounted) return;

    setState(() {
      _warehouses = rows;
    });

    if (_productId != null) {
      await _loadFreshProduct();
    } else if (_selectedWarehouses.isEmpty) {
      _addWarehouseRow();
    }
  } catch (e) {
    if (!mounted) return;
    setState(() => _warehouseError = e.toString());
  } finally {
    if (mounted) setState(() => _loadingWarehouses = false);
  }
}

Future<void> _loadFreshProduct() async {
  if (_productId == null) return;

  try {
    final fresh = await Api.fetchProductById(_productId!);
    if (!mounted) return;

    for (final w in _selectedWarehouses) {
      final c = w['stockQtyController'];
      if (c is TextEditingController) {
        c.dispose();
      }
    }

    final Map<int, Map<String, dynamic>> uniqueWarehouses = {};

    final freshWarehouses = (fresh['warehouses'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    for (final w in freshWarehouses) {
      final idRaw = w['warehouseID'];
      if (idRaw == null) continue;

      final id = (idRaw as num).toInt();
      final qty = _parseDouble((w['stockQty'] ?? 0).toString()) ?? 0;

      if (uniqueWarehouses.containsKey(id)) {
        final oldController =
            uniqueWarehouses[id]!['stockQtyController'] as TextEditingController;

        final oldQty = _parseDouble(oldController.text) ?? 0;
        oldController.text = (oldQty + qty).toStringAsFixed(0);
      } else {
        uniqueWarehouses[id] = {
          'warehouseID': id,
          'warehouseName': (w['warehouseName'] ?? '').toString(),
          'stockQtyController': TextEditingController(
            text: qty.toStringAsFixed(0),
          ),
        };
      }
    }

    setState(() {
      _selectedWarehouses = uniqueWarehouses.values.toList();

      if (_selectedWarehouses.isEmpty) {
        _selectedWarehouses.add({
          'warehouseID': null,
          'warehouseName': '',
          'stockQtyController': TextEditingController(text: '0'),
        });
      }
    });
  } catch (e) {
    debugPrint('Güncel ürün detayı alınamadı: $e');
  }
}

void _addWarehouseRow() {
  setState(() {
    _selectedWarehouses.add({
      'warehouseID': null,
      'warehouseName': '',
      'stockQtyController': TextEditingController(text: '0'),
    });
  });
}

void _removeWarehouseRow(int index) {
  final c = _selectedWarehouses[index]['stockQtyController'];
  if (c is TextEditingController) {
    c.dispose();
  }

  setState(() {
    _selectedWarehouses.removeAt(index);
  });
}

double _totalStockFromWarehouses() {
  double total = 0;
  for (final w in _selectedWarehouses) {
    final c = w['stockQtyController'] as TextEditingController;
    total += _parseDouble(c.text) ?? 0;
  }
  return total;
}

  Future<void> _pickCategory() async {
    if (_loadingCats) return;

    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Container(
                margin: const EdgeInsets.all(14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Kategori Seç',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 420,
                      child: _categories.isEmpty
                          ? const Center(child: Text('Kategori yok.'))
                          : ListView.builder(
                              itemCount: _categories.length,
                              itemBuilder: (ctx, i) {
                                final c = _categories[i];
                                final id = c['categoryID'];
                                final name = (c['categoryName'] ?? '')
                                    .toString();
                                final selected =
                                    _categoryId != null && id == _categoryId;

                                return ListTile(
                                  leading: Icon(
                                    selected
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                    color: selected
                                        ? const Color(0xFF315A67)
                                        : Colors.black26,
                                  ),
                                  title: Text(name),
                                  onTap: () => Navigator.pop(ctx, c),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (selected != null) {
      setState(() {
        _categoryId = (selected['categoryID'] as num).toInt();
        _categoryName = (selected['categoryName'] ?? 'Kategori Seçiniz')
            .toString();
      });
    }
  }

  double? _parseDouble(String s) =>
      s.trim().isEmpty ? null : double.tryParse(s.replaceAll(',', '.'));

  Future<void> _save() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lütfen kategori seçiniz.')));
      return;
    }

   final Map<int, double> warehouseTotals = {};

for (final w in _selectedWarehouses) {
  final id = w['warehouseID'];
  final c = w['stockQtyController'] as TextEditingController;

  if (id == null) continue;

  final warehouseId = (id as num).toInt();
  final qty = _parseDouble(c.text) ?? 0;

  warehouseTotals[warehouseId] = (warehouseTotals[warehouseId] ?? 0) + qty;
}

final warehousesPayload = warehouseTotals.entries.map((e) {
  return {
    "warehouseID": e.key,
    "stockQty": e.value,
  };
}).toList();
  

if (warehousesPayload.isEmpty) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Lütfen en az bir depo seçiniz.')),
  );
  return;
}

final body = <String, dynamic>{
  "categoryID": _categoryId,
  "name": _nameController.text.trim(),
  "productCode": _codeController.text.trim().isEmpty
      ? null
      : _codeController.text.trim(),
  "unit": _unitController.text.trim().isEmpty
      ? null
      : _unitController.text.trim(),
  "costPrice": _parseDouble(_costPriceController.text) ?? 0,
  "salesPrice": _parseDouble(_salesPriceController.text) ?? 0,
  "barcode": _barcodeController.text.trim().isEmpty
      ? null
      : _barcodeController.text.trim(),
  "criticalStock": _parseDouble(_criticalStockController.text),
  "description": _descController.text.trim().isEmpty
      ? null
      : _descController.text.trim(),
  "stockQty": _totalStockFromWarehouses(),
  "warehouses": warehousesPayload,
};

    setState(() => _saving = true);

    try {
      if (_productId == null) {
        await Api.addProduct(body);
      } else {
        await Api.updateProduct(_productId!, body);
      }

      if (!mounted) return;
      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _productId == null ? 'Ürün eklendi.' : 'Ürün güncellendi.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $msg')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _productId != null;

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
                          isEdit ? 'ÜRÜN DÜZENLE' : 'YENİ ÜRÜN',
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

            // ✅ Scrollable content
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                shrinkWrap: true,
                children: [
                  
                  

                  // Category picker
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kategori',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _pickCategory,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.category_outlined,
                                  color: Color(0xFF315A67),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _categoryName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (_loadingCats)
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ),
                        if (_catError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Kategori hatası: $_catError',
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  _SectionCard(
                    child: Column(
                      children: [
                        _modernField(
                          _nameController,
                          'Adı',
                          icon: Icons.text_fields,
                          required: true,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _modernField(
                                _codeController,
                                'Ürün Kodu',
                                icon: Icons.qr_code_2,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _modernField(
                                _unitController,
                                'Birim (Adet/Kg)',
                                icon: Icons.straighten,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _modernField(
                                _costPriceController,
                                'Maliyet',
                                icon: Icons.price_change_outlined,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _modernField(
                                _salesPriceController,
                                'Satış',
                                icon: Icons.payments_outlined,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _modernField(
                          _barcodeController,
                          'Barkod',
                          icon: Icons.document_scanner_outlined,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 10),
                        _modernField(
                          _criticalStockController,
                          'Kritik Stok',
                          icon: Icons.warning_amber_rounded,
                          keyboardType: TextInputType.number,
                          helper: 'Altına düşerse kritik görünsün',
                        ),
                        const SizedBox(height: 10),
                        const SizedBox(height: 10),
                          _buildWarehouseSection(),
                          const SizedBox(height: 10),
                        const SizedBox(height: 10),
                        _modernField(
                          _descController,
                          'Açıklama',
                          icon: Icons.notes_rounded,
                          maxLines: 3,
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
                      label: Text(isEdit ? 'ÜRÜNÜ GÜNCELLE' : 'ÜRÜN EKLE'),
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

Widget _buildWarehouseSection() {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.black12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.warehouse_outlined, color: Color(0xFF315A67)),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Depolar',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
            TextButton.icon(
              onPressed: _addWarehouseRow,
              icon: const Icon(Icons.add),
              label: const Text('Depo Ekle'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_loadingWarehouses)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: CircularProgressIndicator(),
          ),
        if (_warehouseError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Depo hatası: $_warehouseError',
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        if (_selectedWarehouses.isEmpty)
          const Text('Henüz depo eklenmedi.')
        else
          ...List.generate(_selectedWarehouses.length, (index) {
            final row = _selectedWarehouses[index];
            final qtyController =
                row['stockQtyController'] as TextEditingController;
            final selectedId = row['warehouseID'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: DropdownButtonFormField<int>(
                      value: selectedId,
                      decoration: InputDecoration(
                        labelText: 'Depo',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _warehouses.map((w) {
                        final id = (w['warehouseID'] as num).toInt();
                        final name = (w['warehouseName'] ?? '').toString();
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        final selected = _warehouses.firstWhere(
                          (w) => (w['warehouseID'] as num).toInt() == value,
                        );
                        setState(() {
                          row['warehouseID'] = value;
                          row['warehouseName'] =
                              (selected['warehouseName'] ?? '').toString();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TextFormField(
                      controller: qtyController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Adet',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Sil',
                    onPressed: _selectedWarehouses.length == 1
                        ? null
                        : () => _removeWarehouseRow(index),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 6),
        Text(
          'Toplam stok: ${_totalStockFromWarehouses().toStringAsFixed(0)} adet',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF315A67),
          ),
        ),
      ],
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
    String? helper,
  }) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: (v) {
        if (required && (v == null || v.trim().isEmpty))
          return '$label zorunludur.';
        return null;
      },
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF315A67)),
        labelText: label,
        helperText: helper,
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
