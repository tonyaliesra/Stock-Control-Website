import 'package:flutter/material.dart';
import 'api.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}


class _CategoriesPageState extends State<CategoriesPage> {
  bool _loading = false;
  String? _error;

  int _totalProducts = 0;
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    
    _loadAll();
  }
Future<void> _showSubCategories(Map<String, dynamic> category) async {
  final id = (category['categoryID'] as num).toInt();
  final name = (category['categoryName'] ?? '').toString();

  try {
    final subs = await Api.fetchSubCategories(id);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text('$name - Alt Kategoriler'),
          content: subs.isEmpty
              ? const Text('Alt kategori yok.')
              : SizedBox(
                  width: 300,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: subs.length,
                    itemBuilder: (_, i) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('• ${subs[i]}'),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Hata: $e')),
    );
  }
}


Future<void> _showCategoryProducts(Map<String, dynamic> category) async {
  final id = (category['categoryID'] as num).toInt();
  final name = (category['categoryName'] ?? '').toString();

  try {
    final products = await Api.fetchCategoryProducts(id);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text('$name - Ürün Çeşitleri'),
          content: products.isEmpty
              ? const Text('Bu kategoride ürün bulunamadı.')
              : SizedBox(
                  width: 520,
                  height: 420,
                  child: ListView.separated(
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const Divider(height: 16),
                    itemBuilder: (_, i) {
                      final p = products[i];

                      final productName = (p['name'] ?? '').toString();
                      final code = (p['productCode'] ?? '').toString();
                      final stock = p['stockQty'] ?? 0;
                      final critical = p['criticalStock'] ?? 0;
                      final price = p['salesPrice'] ?? 0;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.inventory_2_outlined,
                          color: Color(0xFF315A67),
                        ),
                        title: Text(
                          productName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          'Kod: ${code.isEmpty ? "-" : code} | Stok: $stock | Kritik: $critical | Satış: $price',
                        ),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Hata: $e')),
    );
  }
}

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final total = await Api.fetchTotalProductCount();
      final cats = await Api.fetchCategories();

      if (!mounted) return;
      setState(() {
        _totalProducts = total;
        _categories = cats;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _categories = [];
        _totalProducts = 0;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ✅ Modern popup sheet: ekle / düzenle
  Future<void> _openCategorySheet({Map<String, dynamic>? category}) async {
    final isEdit = category != null;

    final controller = TextEditingController(
      text: isEdit ? (category!['categoryName'] ?? '').toString() : '',
    );

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryFormSheet(
      title: isEdit ? 'Kategori Düzenle' : 'Kategori Ekle',
      initialName: controller.text,
      initialSubCategory: isEdit
          ? (category!['subCategoryName'] ?? '').toString()
          : '',
    ),
    );

    if (ok != true) return;

    // sheet içinden sonucu alalım:
    // sheet Navigator.pop(ctx, {'ok':true,'name':...}) gibi döndürseydi daha iyiydi,
    // ama basit tutalım: aşağıda sheet zaten name'i döndürüyor (String)
    // bu yüzden bool yerine dynamic kullanalım:
  }

  Future<void> _openCategorySheet2({Map<String, dynamic>? category}) async {
    final isEdit = category != null;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryFormSheet(
  title: isEdit ? 'Kategori Düzenle' : 'Kategori Ekle',
  initialName: isEdit ? (category!['categoryName'] ?? '').toString() : '',
  initialSubCategory: isEdit
      ? (category!['subCategoryName'] ?? '').toString()
      : '',
),
    );

    if (result == null) return;

    final name = (result['name'] ?? '').toString().trim();
    final sub = (result['sub'] ?? '').toString().trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kategori adı boş olamaz.')));
      return;
    }

    try {
      if (isEdit) {
        final id = (category!['categoryID'] as num).toInt();
        await Api.updateCategory(
        categoryId: id,
        categoryName: name,
        subCategoryName: sub.isEmpty ? null : sub,
      );
      } else {
        await Api.addCategory(
        categoryName: name,
        subCategoryName: sub.isEmpty ? null : sub,
      );
      }

      await _loadAll();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Kategori güncellendi.' : 'Kategori eklendi.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $msg')));
    }
  }

  // ✅ Silme onayı (aynı ama modern dialog)
  Future<void> _confirmDelete(Map<String, dynamic> category) async {
    final id = (category['categoryID'] as num).toInt();
    final name = (category['categoryName'] ?? '').toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Silme Onayı'),
          content: Text('“$name” kategorisini silmek istiyor musun?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7E1B1B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (ok != true) return;

    try {
      await Api.deleteCategory(id);
      await _loadAll();

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Kategori silindi: $name')));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Silme hatası: $msg')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final catCount = _categories.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KATEGORİLER'),
        backgroundColor: const Color(0xFF315A67),
        actions: [
          IconButton(onPressed: _loadAll, icon: const Icon(Icons.refresh)),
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
            const SizedBox(height: 12),

            // ✅ Üst özet kartı + buton
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.82),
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
                        Icons.category_rounded,
                        color: Color(0xFF315A67),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Toplam Ürün Çeşidi: $_totalProducts',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kategori Sayısı: $catCount',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF315A67),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () => _openCategorySheet2(),
                      icon: const Icon(Icons.add),
                      label: const Text('Kategori Ekle'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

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
        child: Text(
          'Hata: $_error',
          style: const TextStyle(color: Colors.red),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_categories.isEmpty) {
      return const Center(
        child: Text(
          'Kategori bulunamadı.',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final c = _categories[index];
        final name = (c['categoryName'] ?? '').toString();
        final subCount = c['subCategoryCount'] ?? 0;
        final productCount = c['productCount'] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.86),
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
              // Sol: icon / badge
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF315A67).withOpacity(0.18),
                      const Color(0xFF6A8B96).withOpacity(0.12),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.folder_rounded,
                  color: Color(0xFF315A67),
                ),
              ),
              const SizedBox(width: 12),

              // Orta: bilgiler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _clickableMiniChip(
                          text: 'Alt: $subCount',
                          onTap: () => _showSubCategories(c),
                        ),
                        _clickableMiniChip(
                            text: 'Ürün: $productCount',
                            onTap: () => _showCategoryProducts(c),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // Sağ: action pill’leri
              Column(
                children: [
                  _actionPill(
                    color: const Color(0xFF315A67),
                    icon: Icons.edit,
                    onTap: () => _openCategorySheet2(category: c),
                  ),
                  const SizedBox(height: 10),
                  _actionPill(
                    color: const Color(0xFF7E1B1B),
                    icon: Icons.delete,
                    onTap: () => _confirmDelete(c),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _miniChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF315A67).withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF315A67)),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
Widget _clickableMiniChip({
  required String text,
  required VoidCallback onTap,
}) {
  return StatefulBuilder(
    builder: (context, setInnerState) {
      bool hovering = false;

      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setInnerState(() => hovering = true),
        onExit: (_) => setInnerState(() => hovering = false),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: hovering
                  ? const Color(0xFF315A67).withOpacity(0.14)
                  : const Color(0xFF315A67).withOpacity(0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: hovering ? const Color(0xFF315A67) : Colors.black12,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hovering ? Icons.open_in_new_rounded : Icons.account_tree_outlined,
                  size: 16,
                  color: const Color(0xFF315A67),
                ),
                const SizedBox(width: 6),
                Text(
                  text,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: hovering ? const Color(0xFF244852) : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  Widget _actionPill({
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

/// ✅ Modern ekle/düzenle sheet
class _CategoryFormSheet extends StatefulWidget {
  final String title;
  final String initialName;
  final String initialSubCategory;

  const _CategoryFormSheet({
    required this.title,
    required this.initialName,
    required this.initialSubCategory,
  });

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  late final TextEditingController _c;
  late final TextEditingController _subController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.initialName);
    _subController = TextEditingController(text: widget.initialSubCategory);
  }

  @override
  void dispose() {
    _c.dispose();
    _subController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_saving) return;
    final name = _c.text.trim();
    Navigator.pop(context, {
      "name": name,
      "sub": _subController.text.trim(),
    });
  }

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
              padding: const EdgeInsets.all(14),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // handle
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
                        widget.title,
                        style: const TextStyle(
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

                  const SizedBox(height: 10),

                  TextField(
                    controller: _c,
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.category_outlined,
                        color: Color(0xFF315A67),
                      ),
                      labelText: 'Kategori Adı',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),

                  const SizedBox(height: 10),

                    TextField(
                      controller: _subController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.account_tree_outlined,
                          color: Color(0xFF315A67),
                        ),
                        labelText: 'Alt Kategori(ler) (opsiyonel)',
                        hintText: 'Örn: Bluetooth, Earbuds, Speakers',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                  const SizedBox(height: 14),

                  SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF315A67),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _saving ? null : _submit,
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
                      label: const Text('KAYDET'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
