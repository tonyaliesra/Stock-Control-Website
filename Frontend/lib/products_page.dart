import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'product_form_page.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  bool _loading = false;
  String? _error;

  String _search = '';
  String _sort = 'name_asc';

  Timer? _debounce;
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _products = [];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final rows = await Api.fetchProducts(
        search: _search.trim().isEmpty ? null : _search.trim(),
        sort: _sort,
      );
      if (!mounted) return;
      setState(() => _products = rows);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _products = [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String v) {
    setState(() => _search = v);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _loadProducts();
    });
  }

  Future<void> _openNewProduct() async {
    final changed = await ProductFormPage.openSheet(context);
    if (changed == true) await _loadProducts();
  }

  Future<void> _openEditProduct(Map<String, dynamic> p) async {
    final changed = await ProductFormPage.openSheet(context, existing: p);
    if (changed == true) await _loadProducts();
  }

  Future<void> _deleteProduct(Map<String, dynamic> p) async {
    final id = (p['productID'] as num).toInt();
    final name = (p['name'] ?? '').toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Silme Onayı'),
        content: Text('“$name” ürününü silmek istiyor musun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7E1B1B),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await Api.deleteProduct(id);
      await _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ürün silindi: $name')));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Silme hatası: $msg')));
    }
  }

  String _fmtMoney(dynamic v) {
    final n = (v is num) ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0;
    // çok basit TR gösterim
    return n.toStringAsFixed(2).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ÜRÜNLER'),
        backgroundColor: const Color(0xFF315A67),
        actions: [
          IconButton(onPressed: _loadProducts, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF315A67),
        onPressed: _openNewProduct,
        icon: const Icon(Icons.add),
        label: const Text("Yeni Ürün"),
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

            // ✅ Modern top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  // Search
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: 'Ürün ara (ad/kod/kategori)',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          suffixIcon: _searchCtrl.text.trim().isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _onSearchChanged('');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Sort pill
                  _SortPill(
                    value: _sort,
                    onChanged: (v) {
                      setState(() => _sort = v);
                      _loadProducts();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(
        child: Text('Hata: $_error', style: const TextStyle(color: Colors.red)),
      );
    }

    if (_products.isEmpty) {
      return const Center(
        child: Text(
          'Ürün bulunamadı.',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final p = _products[index];
        final name = (p['name'] ?? '').toString();
        final code = (p['productCode'] ?? '').toString();
        final category = (p['categoryName'] ?? '').toString();

        final stock = p['stockQty'] ?? 0;
        final price = p['salesPrice'] ?? 0;

        final warehouses = (p['warehouses'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        final warehouseText = warehouses.isEmpty
            ? 'Depo bilgisi yok'
            : warehouses
                  .map((w) => '${w['warehouseName']} (${w['stockQty']} Adet)')
                  .join(', ');

        final criticalStock = p['criticalStock'];
        final isCritical =
            criticalStock != null &&
            (p['stockQty'] as num) < (criticalStock as num);

        return _ProductCard(
          code: code,
          name: name,
          category: category,
          totalStockText: '${stock.toString()} adet',
          warehouseText: warehouseText,
          priceText: '${_fmtMoney(price)} TL',
          isCritical: isCritical,
          onTap: () => _openEditProduct(p),
          onLongPress: () => _deleteProduct(p),
        );
      },
    );
  }
}

/* ---------------- UI Components ---------------- */

class _SortPill extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _SortPill({required this.value, required this.onChanged});

  String _label(String v) {
    switch (v) {
      case 'name_asc':
        return 'İsim AZ';
      case 'name_desc':
        return 'İsim ZA';
      case 'stock_desc':
        return 'Stok ↓';
      case 'stock_asc':
        return 'Stok ↑';
      default:
        return 'Sırala';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(12),
          items: const [
            DropdownMenuItem(value: 'name_asc', child: Text('İsim - AZ')),
            DropdownMenuItem(value: 'name_desc', child: Text('İsim - ZA')),
            DropdownMenuItem(value: 'stock_desc', child: Text('Stok Çok → Az')),
            DropdownMenuItem(value: 'stock_asc', child: Text('Stok Az → Çok')),
          ],
          onChanged: (v) {
            if (v == null) return;
            onChanged(v);
          },
          icon: const Icon(Icons.tune),
          selectedItemBuilder: (context) {
            return ['name_asc', 'name_desc', 'stock_desc', 'stock_asc']
                .map(
                  (k) => Row(
                    children: [
                      const Icon(Icons.swap_vert, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        _label(k),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                )
                .toList();
          },
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final String code;
  final String name;
  final String category;
  final String totalStockText;
  final String warehouseText;
  final String priceText;
  final bool isCritical;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ProductCard({
    required this.code,
    required this.name,
    required this.category,
    required this.totalStockText,
    required this.warehouseText,
    required this.priceText,
    required this.isCritical,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Colors.white.withOpacity(0.92),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      const Color(0xFF315A67).withOpacity(0.25),
                      const Color(0xFF6A8B96).withOpacity(0.18),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: Color(0xFF315A67),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: RichText(
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '$code - $name ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                TextSpan(
                                  text: '($totalStockText)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: isCritical
                                        ? const Color(0xFF7E1B1B)
                                        : const Color(0xFF315A67),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isCritical) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE5E5),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(
                                  0xFF7E1B1B,
                                ).withOpacity(0.25),
                              ),
                            ),
                            child: const Text(
                              'Kritik',
                              style: TextStyle(
                                color: Color(0xFF7E1B1B),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.isEmpty ? 'Kategori yok' : category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      warehouseText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    priceText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.black45,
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