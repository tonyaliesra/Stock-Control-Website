import 'package:flutter/material.dart';
import 'api.dart';

class WarehouseStockPage extends StatefulWidget {
  final String? userName;
  final String? email;
  final String? businessName;

  const WarehouseStockPage({
    super.key,
    this.userName,
    this.email,
    this.businessName,
  });

  @override
  State<WarehouseStockPage> createState() => _WarehouseStockPageState();
}

class _WarehouseStockPageState extends State<WarehouseStockPage> {
  static const Color _accent = Color(0xFF315A67);
  static const Color _accent2 = Color(0xFF6A8B96);
  static const Color _bg1 = Color(0xFFEFF4F5);
  static const Color _bg2 = Color(0xFFD5E1E3);

  bool _loading = false;
  String? _error;

  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _tableScrollController = ScrollController();

  String _searchText = '';
  String _selectedWarehouse = 'Tümü';
  String _selectedStatus = 'Tümü';

  int _page = 1;
  final int _pageSize = 100;
  bool _isFetchingMore = false;
  bool _hasMore = true;

  List<Map<String, dynamic>> _rows = [];
  List<String> _warehouseOptions = ['Tümü'];

  int _warehouseCount = 0;
  int _productCount = 0;
  int _criticalCount = 0;
  int _outOfStockCount = 0;
  double _monthlySalesAmount = 0;

  String _fmtCurrency(dynamic v) {
    final n = _asDouble(v);
    return '${n.toStringAsFixed(2).replaceAll('.', ',')} ₺';
  }

  @override
  void initState() {
    super.initState();

    _loadWarehouses();

    _tableScrollController.addListener(() {
      if (_tableScrollController.position.pixels >=
              _tableScrollController.position.maxScrollExtent - 200 &&
          !_isFetchingMore &&
          _hasMore &&
          !_loading) {
        _loadMore();
      }
    });

    _refresh();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tableScrollController.dispose();
    super.dispose();
  }

  double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _fmtNumber(dynamic v) {
    final n = _asDouble(v);
    final isInt = n == n.roundToDouble();
    return isInt
        ? n.toStringAsFixed(0)
        : n.toStringAsFixed(2).replaceAll('.', ',');
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Kritik':
        return const Color(0xFFB3261E);
      case 'Stok Yok':
        return const Color(0xFF7E1B1B);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Map<String, dynamic> _mapRow(dynamic e) {
    return {
      'warehouseName': e['warehouseName'],
      'warehouseCode': e['warehouseCode'],
      'productCode': e['productCode'],
      'productName': e['productName'],
      'categoryName': e['categoryName'],
      'unit': e['unit'],
      'stockQty': e['stockQty'],
      'criticalStock': e['criticalStock'],
      'status': e['durum'] ?? e['Durum'] ?? '',
    };
  }

  int get _criticalWarehouseCount {
    final set = _rows
        .where((e) => (e['status'] ?? '').toString() == 'Kritik')
        .map((e) => (e['warehouseName'] ?? '').toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    return set.length;
  }

    Future<void> _loadWarehouses() async {
    try {
      final data = await Api.fetchWarehouses();
      if (!mounted) return;

      final uniqueWarehouses =
          data
              .map((e) => (e['warehouseName'] ?? '').toString().trim()) // ✅ FIX
              .where((e) => e.isNotEmpty && e != 'Tümü')
              .toSet()
              .toList()
            ..sort();

      setState(() {
        _warehouseOptions = ['Tümü', ...uniqueWarehouses];

        if (!_warehouseOptions.contains(_selectedWarehouse)) {
          _selectedWarehouse = 'Tümü';
        }
      });
    } catch (_) {}
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _hasMore = true;
    });

    try {
      final summary = await Api.fetchWarehouseSummary(
        search: _searchText,
        warehouse: _selectedWarehouse,
        status: _selectedStatus,
      );

      final data = await Api.fetchWarehouseStocks(
        search: _searchText,
        warehouse: _selectedWarehouse,
        status: _selectedStatus,
        page: _page,
        pageSize: _pageSize,
      );

      if (!mounted) return;

      setState(() {
        _warehouseCount =
            (summary['totalWarehouse'] ?? summary['TotalWarehouse'] ?? 0)
                as int;
        _productCount =
            (summary['totalProductRecord'] ??
                    summary['TotalProductRecord'] ??
                    0)
                as int;
        _criticalCount =
            (summary['criticalStockCount'] ??
                    summary['CriticalStockCount'] ??
                    0)
                as int;
        _outOfStockCount =
            (summary['outOfStockCount'] ?? summary['OutOfStockCount'] ?? 0)
                as int;

        _monthlySalesAmount = _asDouble(
          summary['monthlySalesAmount'] ?? summary['MonthlySalesAmount'],
        );

        _rows = data.map((e) => _mapRow(e)).toList();
        _hasMore = data.length == _pageSize;
      });

      await _loadWarehouses();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_isFetchingMore || !_hasMore || _loading) return;

    setState(() {
      _isFetchingMore = true;
    });

    final nextPage = _page + 1;

    try {
      final data = await Api.fetchWarehouseStocks(
        search: _searchText,
        warehouse: _selectedWarehouse,
        status: _selectedStatus,
        page: nextPage,
        pageSize: _pageSize,
      );

      if (!mounted) return;

      setState(() {
        _page = nextPage;
        _rows.addAll(data.map((e) => _mapRow(e)).toList());
        _hasMore = data.length == _pageSize;
      });
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isFetchingMore = false;
    });
  }

  Future<void> _openProductListSheet({
    required String title,
    String? status,
    String? warehouse,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WarehouseProductsSheet(
        title: title,
        status: status,
        warehouse: warehouse ?? _selectedWarehouse,
        searchText: _searchText,
        accent: _accent,
        statusColorBuilder: _statusColor,
        formatNumber: _fmtNumber,
      ),
    );
  }

  Future<void> _showAddWarehouseDialog() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final locationCtrl = TextEditingController();

    bool saving = false;

    InputDecoration deco({required String hint, required IconData icon}) {
      return InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: _accent),
        filled: true,
        fillColor: const Color(0xFFF4F6F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _accent.withOpacity(0.35)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
      );
    }

    await showDialog(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              child: Container(
                width: 760,
                constraints: const BoxConstraints(maxWidth: 760),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFA),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Yeni Depo Ekle',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameCtrl,
                      decoration: deco(
                        hint: 'Depo Adı',
                        icon: Icons.warehouse_outlined,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: codeCtrl,
                      decoration: deco(
                        hint: 'Depo Kodu',
                        icon: Icons.qr_code_2_rounded,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: locationCtrl,
                      decoration: deco(
                        hint: 'Adres / Konum',
                        icon: Icons.location_on_outlined,
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final code = codeCtrl.text.trim();
                                final location = locationCtrl.text.trim();

                                if (name.isEmpty || code.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Depo adı ve depo kodu zorunlu.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() {
                                  saving = true;
                                });

                                try {
                                  await Api.createWarehouse(
                                    name: name,
                                    code: code,
                                    location: location,
                                  );

                                  if (!mounted) return;
                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Depo başarıyla eklendi.'),
                                    ),
                                  );

                                  await _loadWarehouses();
                                  await _refresh();
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Depo eklenemedi: $e'),
                                    ),
                                  );
                                  setDialogState(() {
                                    saving = false;
                                  });
                                }
                              },
                        icon: saving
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
                          saving ? 'Kaydediliyor...' : 'Kaydet',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.userName?.trim().isNotEmpty == true
        ? widget.userName!
        : 'Kullanıcı';
    final businessName = widget.businessName?.trim().isNotEmpty == true
        ? widget.businessName!
        : 'İşletme';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Depo Stok Kontrol'),
        backgroundColor: _accent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.12),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _showAddWarehouseDialog,
              icon: const Icon(Icons.add),
              label: const Text('Ekle'),
            ),
          ),
          IconButton(
            tooltip: 'Yenile',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bg1, _bg2],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _headerCard(businessName, userName)),
                        const SizedBox(width: 10),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: _accent2,
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 14,
                            ),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Yenile'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final narrow = c.maxWidth < 980;

                          final leftPanel = SingleChildScrollView(
                            child: _summaryPanel(
                              context: context,
                              warehouseCount: _warehouseCount,
                              productCount: _productCount,
                              criticalWarehouseCount: _criticalWarehouseCount,
                              criticalCount: _criticalCount,
                              outOfStockCount: _outOfStockCount,
                            ),
                          );

                          final rightPanel = Column(
                            children: [
                              _sectionCard(
                                title: 'Depo Filtreleri',
                                child: _filterArea(),
                              ),
                              const SizedBox(height: 14),
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.65),
                                    borderRadius: BorderRadius.circular(22),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                          horizontal: 14,
                                        ),
                                        decoration: const BoxDecoration(
                                          color: Colors.black,
                                          borderRadius: BorderRadius.only(
                                            topLeft: Radius.circular(22),
                                            topRight: Radius.circular(22),
                                          ),
                                        ),
                                        child: const Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Depo Stok Listesi',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _buildTableArea(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );

                          if (narrow) {
                            return Column(
                              children: [
                                leftPanel,
                                const SizedBox(height: 10),
                                Expanded(child: rightPanel),
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 300,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: c.maxHeight,
                                  ),
                                  child: leftPanel,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: rightPanel),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerCard(String businessName, String userName) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _accent.withOpacity(0.12),
            ),
            child: const Icon(Icons.warehouse_rounded, color: _accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Depo ve stok kontrol ekranı',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            userName,
            style: const TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPanel({
    required BuildContext context,
    required int warehouseCount,
    required int productCount,
    required int criticalWarehouseCount,
    required int criticalCount,
    required int outOfStockCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Depo Özeti',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kartlara tıklayınca ürünler sayfalı olarak yüklenir.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _metricCard(
            title: 'Toplam Depo',
            value: warehouseCount.toString(),
            icon: Icons.warehouse_outlined,
            onTap: null,
          ),
          const SizedBox(height: 10),
          _metricCard(
            title: 'Ürün Kayıt',
            value: productCount.toString(),
            icon: Icons.inventory_2_outlined,
            onTap: () {
              _openProductListSheet(title: 'Filtrelenen Ürünler', status: null);
            },
          ),
          const SizedBox(height: 10),
          _metricCard(
            title: 'Aylık Satış',
            value: _fmtCurrency(_monthlySalesAmount),
            icon: Icons.payments_outlined,
            onTap: null,
          ),
          const SizedBox(height: 10),
          _metricCard(
            title: 'Kritik Stok',
            value: criticalCount.toString(),
            icon: Icons.warning_amber_rounded,
            isCritical: true,
            onTap: () {
              _openProductListSheet(
                title: 'Kritik Stoktaki Ürünler',
                status: 'Kritik',
              );
            },
          ),
          const SizedBox(height: 10),
          _metricCard(
            title: 'Stok Yok',
            value: outOfStockCount.toString(),
            icon: Icons.remove_shopping_cart_outlined,
            isCritical: true,
            onTap: () {
              _openProductListSheet(
                title: 'Stoğu Olmayan Ürünler',
                status: 'Stok Yok',
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required IconData icon,
    bool isCritical = false,
    VoidCallback? onTap,
  }) {
    final accent = isCritical ? const Color(0xFFB3261E) : _accent;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: accent.withOpacity(0.12),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (onTap != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.black38,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: accent,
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

  Widget _filterArea() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) {
                  setState(() => _searchText = v);
                },
                onSubmitted: (_) async {
                  await _refresh();
                },
                decoration: InputDecoration(
                  hintText: 'Ürün adı, ürün kodu veya kategori ara',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.92),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _dropdownBox(
                value: _selectedWarehouse,
                items: _warehouseOptions,
                onChanged: (v) async {
                  setState(() => _selectedWarehouse = v!);
                  await _refresh();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _dropdownBox(
                value: _selectedStatus,
                items: const ['Tümü', 'Normal', 'Kritik', 'Stok Yok'],
                onChanged: (v) async {
                  setState(() => _selectedStatus = v!);
                  await _refresh();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dropdownBox({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          onChanged: onChanged,
          items: items
              .map(
                (e) => DropdownMenuItem<String>(
                  value: e,
                  child: Text(e, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTableArea() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Text('Hata: $_error', style: const TextStyle(color: Colors.red)),
      );
    }

    if (_rows.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 44, color: Colors.black26),
            SizedBox(height: 10),
            Text(
              'Kayıt bulunamadı',
              style: TextStyle(fontSize: 18, color: Colors.black45),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
      child: Scrollbar(
        thumbVisibility: true,
        controller: _tableScrollController,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 1180),
            child: SingleChildScrollView(
              controller: _tableScrollController,
              scrollDirection: Axis.vertical,
              child: Column(
                children: [
                  DataTable(
                    columnSpacing: 28,
                    headingRowColor: MaterialStateProperty.all(
                      _accent.withOpacity(0.10),
                    ),
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 72,
                    columns: const [
                      DataColumn(label: Text('Depo')),
                      DataColumn(label: Text('Kod')),
                      DataColumn(label: Text('Ürün Kodu')),
                      DataColumn(label: Text('Ürün Adı')),
                      DataColumn(label: Text('Kategori')),
                      DataColumn(label: Text('Birim')),
                      DataColumn(label: Text('Stok')),
                      DataColumn(label: Text('Kritik')),
                      DataColumn(label: Text('Durum')),
                    ],
                    rows: _rows.map((row) {
                      final status = (row['status'] ?? '').toString();
                      final statusColor = _statusColor(status);

                      return DataRow(
                        cells: [
                          DataCell(
                            SizedBox(
                              width: 140,
                              child: Text(
                                (row['warehouseName'] ?? '').toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            Text((row['warehouseCode'] ?? '').toString()),
                          ),
                          DataCell(Text((row['productCode'] ?? '').toString())),
                          DataCell(
                            SizedBox(
                              width: 300,
                              child: Text(
                                (row['productName'] ?? '').toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 200,
                              child: Text(
                                (row['categoryName'] ?? '').toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(Text((row['unit'] ?? '-').toString())),
                          DataCell(Text(_fmtNumber(row['stockQty']))),
                          DataCell(Text(_fmtNumber(row['criticalStock']))),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                  if (_isFetchingMore)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: const BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }
}

class _WarehouseProductsSheet extends StatefulWidget {
  final String title;
  final String? status;
  final String warehouse;
  final String searchText;
  final Color accent;
  final Color Function(String status) statusColorBuilder;
  final String Function(dynamic value) formatNumber;

  const _WarehouseProductsSheet({
    required this.title,
    required this.status,
    required this.warehouse,
    required this.searchText,
    required this.accent,
    required this.statusColorBuilder,
    required this.formatNumber,
  });

  @override
  State<_WarehouseProductsSheet> createState() =>
      _WarehouseProductsSheetState();
}

class _WarehouseProductsSheetState extends State<_WarehouseProductsSheet> {
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  final int _pageSize = 50;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchFirstPage();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 150 &&
          !_loadingMore &&
          _hasMore) {
        _fetchMore();
      }
    });
  }

  Map<String, dynamic> _mapRow(dynamic e) {
    return {
      'warehouseName': e['warehouseName'],
      'warehouseCode': e['warehouseCode'],
      'productCode': e['productCode'],
      'productName': e['productName'],
      'categoryName': e['categoryName'],
      'unit': e['unit'],
      'stockQty': e['stockQty'],
      'criticalStock': e['criticalStock'],
      'status': e['durum'] ?? e['Durum'] ?? '',
    };
  }

  Future<void> _fetchFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _hasMore = true;
      _items.clear();
    });

    try {
      final data = await Api.fetchWarehouseStocks(
        search: widget.searchText,
        warehouse: widget.warehouse,
        status: widget.status ?? 'Tümü',
        page: _page,
        pageSize: _pageSize,
      );

      if (!mounted) return;

      setState(() {
        _items.addAll(data.map((e) => _mapRow(e)).toList());
        _hasMore = data.length == _pageSize;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _fetchMore() async {
    if (_loadingMore || !_hasMore) return;

    setState(() {
      _loadingMore = true;
    });

    final nextPage = _page + 1;

    try {
      final data = await Api.fetchWarehouseStocks(
        search: widget.searchText,
        warehouse: widget.warehouse,
        status: widget.status ?? 'Tümü',
        page: nextPage,
        pageSize: _pageSize,
      );

      if (!mounted) return;

      setState(() {
        _page = nextPage;
        _items.addAll(data.map((e) => _mapRow(e)).toList());
        _hasMore = data.length == _pageSize;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warehouseLabel = widget.warehouse == 'Tümü'
        ? 'Tüm Depolar'
        : widget.warehouse;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 5,
            margin: const EdgeInsets.only(top: 10, bottom: 12),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        warehouseLabel,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Text(
                      'Hata: $_error',
                      style: const TextStyle(color: Colors.red),
                    ),
                  )
                : _items.isEmpty
                ? const Center(
                    child: Text(
                      'Gösterilecek ürün bulunamadı',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : ListView.separated(
                    controller: _scrollController,
                    itemCount: _items.length + (_loadingMore ? 1 : 0),
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index >= _items.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final row = _items[index];
                      final status = (row['status'] ?? '').toString();
                      final statusColor = widget.statusColorBuilder(status);

                      return ListTile(
                        title: Text(
                          (row['productName'] ?? '-').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${row['productCode'] ?? '-'} • ${row['warehouseName'] ?? '-'} • Stok: ${widget.formatNumber(row['stockQty'])}',
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
