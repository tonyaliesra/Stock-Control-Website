import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'new_order_page.dart';
import 'dart:convert' show utf8;
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class OrdersListPage extends StatefulWidget {
  const OrdersListPage({super.key});

  @override
  State<OrdersListPage> createState() => _OrdersListPageState();
}

class _OrdersListPageState extends State<OrdersListPage> {
  // ---- THEME COLORS (Product/Payments ile uyumlu) ----
  static const Color _accent = Color(0xFF315A67);
  static const Color _bg1 = Color(0xFFEFF4F5);
  static const Color _bg2 = Color(0xFFD5E1E3);

  bool _loading = false;
  String? _error;

  List<Map<String, dynamic>> _allOrders = [];
  List<Map<String, dynamic>> _filtered = [];

  // Filtreler
  DateTimeRange? _dateRange;
  String _searchText = '';
  String _status = 'Tümü'; // Tümü, Ödendi, Ödenmedi
  String _channel = 'Tümü'; // Tümü + diğerleri
  final List<String> _channels = const [
    'Tümü',
    'Mağaza',
    'Online',
    'Telefon',
    'Pazar Yeri',
    'Diğer',
  ];

  // Seçimler (toplu işlem için)
  final Set<dynamic> _selectedIds = {};

  // Özet rakamlar
  int _summaryCount = 0;
  double _summarySales = 0;
  double _summaryProfit = 0;
  double _summaryUnpaid = 0;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedIds.clear();
    });

    try {
      final rows = await Api.fetchSales();
      _allOrders = List<Map<String, dynamic>>.from(rows);
      _applyFilters();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _allOrders = [];
        _filtered = [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ------------------ FİLTRE UYGULAMA ------------------
  void _applyFilters() {
    List<Map<String, dynamic>> list = List.from(_allOrders);

    // 1) Tarih aralığı (GÜN bazlı)
    final dr = _dateRange;
    if (dr != null) {
      final start = DateUtils.dateOnly(dr.start);
      final end = DateUtils.dateOnly(dr.end);

      list = list.where((o) {
        final dStr = o['OrderDate'] ?? o['orderDate'];
        if (dStr == null) return false;

        final parsed = DateTime.tryParse(dStr.toString());
        if (parsed == null) return false;

        final orderDay = DateUtils.dateOnly(parsed.toLocal());
        return !orderDay.isBefore(start) && !orderDay.isAfter(end);
      }).toList();
    }

    // 2) Ödeme durumu
    if (_status != 'Tümü') {
      final wantPaid = _status == 'Ödendi';
      list = list.where((o) {
        final pr = o['PaymentReceived'] ?? o['paymentReceived'];
        final bool paid = pr == true || pr == 1 || pr == '1' || pr == 'true';
        return paid == wantPaid;
      }).toList();
    }

    // 3) Satış kanalı
    if (_channel != 'Tümü') {
      final sel = _channel.toLowerCase();
      list = list.where((o) {
        final ch = (o['Channel'] ?? o['channel'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        return ch == sel;
      }).toList();
    }

    // 4) Arama metni
    if (_searchText.trim().isNotEmpty) {
      final q = _searchText.toLowerCase();
      list = list.where((o) {
        final id = (o['OrderID'] ?? o['orderID'] ?? '').toString();
        final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
        final note = (o['Note'] ?? o['note'] ?? '').toString();
        final customer = (o['CustomerName'] ?? o['customerName'] ?? '')
            .toString();
        final text = '$id $product $note $customer'.toLowerCase();
        return text.contains(q);
      }).toList();
    }

    // Özet rakamlar
    final count = list.length;
    double totalSales = 0;
    double totalProfit = 0;
    double unpaid = 0;

    for (final o in list) {
      final sales = _asDouble(o['Sales'] ?? o['sales']);
      final profit = _asDouble(o['Profit'] ?? o['profit']);
      final pr = o['PaymentReceived'] ?? o['paymentReceived'];
      final bool paid = pr == true || pr == 1 || pr == '1' || pr == 'true';

      totalSales += sales;
      totalProfit += profit;
      if (!paid) unpaid += sales;
    }

    setState(() {
      _filtered = list;
      _summaryCount = count;
      _summarySales = totalSales;
      _summaryProfit = totalProfit;
      _summaryUnpaid = unpaid;

      _selectedIds.removeWhere(
        (id) => !_filtered.any((o) => (o['OrderID'] ?? o['orderID']) == id),
      );
    });
  }

  double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  // ------------------ TARİH RANGE ------------------
  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initial =
        _dateRange ??
        DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2010),
      lastDate: DateTime(2100),
      initialDateRange: initial,
      builder: (ctx, child) {
        if (child == null) return const SizedBox.shrink();
        return Theme(
          data: Theme.of(
            ctx,
          ).copyWith(colorScheme: const ColorScheme.light(primary: _accent)),
          child: child,
        );
      },
    );

    if (picked != null) {
      setState(() => _dateRange = picked);
      _applyFilters();
    }
  }

  void _clearFilters() {
    setState(() {
      _dateRange = null;
      _searchText = '';
      _status = 'Tümü';
      _channel = 'Tümü';
    });
    _applyFilters();
  }

  // ------------------ TOPLU İŞLEMLER ------------------
  void _toggleSelectAll(bool? v) {
    setState(() {
      if (v == true) {
        _selectedIds
          ..clear()
          ..addAll(
            _filtered
                .map((o) => o['OrderID'] ?? o['orderID'])
                .where((id) => id != null),
          );
      } else {
        _selectedIds.clear();
      }
    });
  }

  void _bulkMarkPaidLocal() {
    if (_selectedIds.isEmpty) return;

    for (final o in _allOrders) {
      final id = o['OrderID'] ?? o['orderID'];
      if (_selectedIds.contains(id)) {
        o['PaymentReceived'] = true;
        o['paymentReceived'] = true;
      }
    }
    _applyFilters();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Seçilen siparişler ekran üzerinde Ödendi yapıldı.\n'
          '(Not: DB güncellemesi için API endpoint eklemen gerekiyor.)',
        ),
      ),
    );
  }

  void _bulkDeleteLocal() {
    if (_selectedIds.isEmpty) return;

    _allOrders.removeWhere(
      (o) => _selectedIds.contains(o['OrderID'] ?? o['orderID']),
    );
    _applyFilters();
    _selectedIds.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Seçilen siparişler listeden kaldırıldı.\n'
          '(Not: DB silme için API endpoint eklemen gerekiyor.)',
        ),
      ),
    );
  }

  // ------------------ CSV EXPORT ------------------
  Future<void> _exportCsv() async {
    if (_filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dışa aktarılacak kayıt yok.')),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln(
      'OrderID;OrderDate;ProductName;CustomerName;Channel;Sales;Profit;PaymentReceived',
    );

    for (final o in _filtered) {
      final id = (o['OrderID'] ?? o['orderID'] ?? '').toString();
      final d = (o['OrderDate'] ?? o['orderDate'] ?? '').toString();
      final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
      final customer = (o['CustomerName'] ?? o['customerName'] ?? '')
          .toString();
      final channel = (o['Channel'] ?? o['channel'] ?? '').toString();
      final sales = _asDouble(o['Sales'] ?? o['sales']).toStringAsFixed(2);
      final profit = _asDouble(o['Profit'] ?? o['profit']).toStringAsFixed(2);
      final pr = o['PaymentReceived'] ?? o['paymentReceived'];
      final bool paid = pr == true || pr == 1 || pr == '1' || pr == 'true';

      buffer.writeln(
        '$id;$d;$product;$customer;$channel;$sales;$profit;${paid ? 'Evet' : 'Hayır'}',
      );
    }

    final csv = buffer.toString();

    if (kIsWeb) {
      final bytes = utf8.encode(csv);
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);

      final anchor = html.AnchorElement(href: url)
        ..setAttribute(
          'download',
          'siparisler_${DateTime.now().millisecondsSinceEpoch}.csv',
        )
        ..click();

      html.Url.revokeObjectUrl(url);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'CSV metni debug konsoluna yazıldı.\n'
            'Cihaza dosya kaydetmek için ayrıca platforma özel geliştirme eklenebilir.',
          ),
        ),
      );
    }
  }

  // ------------------ FILTER SHEET ------------------
  void _openFiltersSheet() {
    showModalBottomSheet(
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
                  color: _bg1,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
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
                              const Text(
                                'FİLTRELER',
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _filterCard(
                      child: Column(
                        children: [
                          _modernDropdown(
                            label: 'Ödeme Durumu',
                            value: _status,
                            items: const ['Tümü', 'Ödendi', 'Ödenmedi'],
                            icon: Icons.payments_outlined,
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() => _status = v);
                              _applyFilters();
                            },
                          ),
                          const SizedBox(height: 10),
                          _modernDropdown(
                            label: 'Satış Kanalı',
                            value: _channel,
                            items: _channels,
                            icon: Icons.storefront_outlined,
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() => _channel = v);
                              _applyFilters();
                            },
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              await _pickDateRange();
                              if (mounted) Navigator.pop(context);
                            },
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
                                  const Icon(Icons.date_range, color: _accent),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _dateRange == null
                                          ? 'Tarih aralığı seç'
                                          : '${_formatShortDate(_dateRange!.start)} - ${_formatShortDate(_dateRange!.end)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              _clearFilters();
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.filter_alt_off),
                            label: const Text('Temizle'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Uygula'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filterCard({required Widget child}) {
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
        prefixIcon: Icon(icon, color: _accent),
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

  // ------------------ TOP SEARCH + CHIPS ------------------
  Widget _buildTopSearchAndFilters() {
    String dateLabel;
    final dr = _dateRange;
    if (dr == null) {
      dateLabel = 'Tarih: Tümü';
    } else {
      dateLabel = '${_formatShortDate(dr.start)} - ${_formatShortDate(dr.end)}';
    }

    final hasAnyFilter =
        _dateRange != null ||
        _searchText.trim().isNotEmpty ||
        _status != 'Tümü' ||
        _channel != 'Tümü';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Sipariş / Ürün / Müşteri ara',
                    prefixIcon: const Icon(Icons.search, color: _accent),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.92),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (val) {
                    _searchText = val;
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openFiltersSheet,
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Filtre'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chipInfo(Icons.date_range, dateLabel, onTap: _pickDateRange),
              _chipInfo(
                Icons.payments_outlined,
                'Ödeme: $_status',
                onTap: _openFiltersSheet,
              ),
              _chipInfo(
                Icons.storefront_outlined,
                'Kanal: $_channel',
                onTap: _openFiltersSheet,
              ),
              if (hasAnyFilter)
                _chipAction(
                  Icons.filter_alt_off,
                  'Temizle',
                  onTap: _clearFilters,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chipInfo(IconData icon, String text, {VoidCallback? onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: _accent),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _chipAction(
    IconData icon,
    String text, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _accent.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _accent.withOpacity(0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: _accent),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  // ------------------ SUMMARY CARDS ------------------
  Widget _buildSummaryCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: _sumCard(
              title: 'Sipariş',
              value: _summaryCount.toString(),
              icon: Icons.receipt_long_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _sumCard(
              title: 'Satış',
              value: _formatNumber(_summarySales),
              icon: Icons.payments_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _sumCard(
              title: 'Kar',
              value: _formatNumber(_summaryProfit),
              icon: Icons.trending_up_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _sumCard(
              title: 'Ödenmeyen',
              value: _formatNumber(_summaryUnpaid),
              icon: Icons.warning_amber_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sumCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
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
            child: Icon(icon, color: _accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------ BULK ACTIONS (MODERN) ------------------
  Widget _buildBulkActionsBarModern() {
    final allSelected =
        _filtered.isNotEmpty && _selectedIds.length == _filtered.length;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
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
          Checkbox(value: allSelected, onChanged: _toggleSelectAll),
          Text(
            '${_selectedIds.length} seçili',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _bulkMarkPaidLocal,
            icon: const Icon(Icons.done_all, size: 18),
            label: const Text('Ödendi'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _bulkDeleteLocal,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  // ------------------ BODY (MODERN) ------------------
  Widget _buildBodyModern() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Text('Hata: $_error', style: const TextStyle(color: Colors.red)),
      );
    }
    if (_filtered.isEmpty) {
      return const Center(
        child: Text(
          'Kayıt bulunamadı.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
      itemCount: _filtered.length,
      itemBuilder: (_, i) => _orderCard(_filtered[i]),
    );
  }

  Widget _orderCard(Map<String, dynamic> o) {
    final id = o['OrderID'] ?? o['orderID'];
    final orderIdText = (id ?? '').toString();

    final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
    final customer = (o['CustomerName'] ?? o['customerName'] ?? '').toString();
    final channel = (o['Channel'] ?? o['channel'] ?? '').toString();

    final salesVal = _asDouble(o['Sales'] ?? o['sales']);
    final profitVal = _asDouble(o['Profit'] ?? o['profit']);

    final pr = o['PaymentReceived'] ?? o['paymentReceived'];
    final bool paid = pr == true || pr == 1 || pr == '1' || pr == 'true';

    final dateIso = (o['OrderDate'] ?? o['orderDate'])?.toString();
    final d = dateIso != null ? DateTime.tryParse(dateIso) : null;
    final dateText = d == null ? '-' : _formatShortDate(d.toLocal());

    final selected = _selectedIds.contains(id);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openOrderDetail(o),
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
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 40,
                  child: Checkbox(
                    value: selected,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedIds.add(id);
                        } else {
                          _selectedIds.remove(id);
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 6),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Sipariş #$orderIdText',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(width: 8),
                          _badge(
                            paid ? 'Ödendi' : 'Ödenmedi',
                            paid
                                ? _accent.withOpacity(0.10)
                                : const Color(0xFFFFE5E5),
                            paid ? _accent : const Color(0xFF7E1B1B),
                          ),
                          const Spacer(),
                          Text(
                            dateText,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        product.isEmpty ? '-' : product,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (customer.trim().isNotEmpty) ...[
                            const Icon(
                              Icons.person_outline,
                              size: 16,
                              color: Colors.black45,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                customer,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          ] else ...[
                            const Spacer(),
                          ],
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.storefront_outlined,
                            size: 16,
                            color: Colors.black45,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            channel.isEmpty ? '-' : channel,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatNumber(salesVal),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kar: ${_formatNumber(profitVal)}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  Future<void> _cancelOrder(Map<String, dynamic> order) async {
  final orderId = (order['OrderID'] ?? order['orderID'] ?? '').toString();

  if (orderId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sipariş numarası bulunamadı.')),
    );
    return;
  }

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Sipariş İptali'),
        content: Text(
          'Sipariş #$orderId iptal edilecek.\n\n'
          'Bu işlemde siparişin düşürdüğü depo stokları geri eklenecek. '
          'Devam etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7E1B1B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('İptal Et'),
          ),
        ],
      );
    },
  );

  if (ok != true) return;

  try {
    await Api.cancelSale(orderId);
    await _loadOrders();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sipariş iptal edildi: #$orderId')),
    );
  } catch (e) {
    if (!mounted) return;
    final msg = e.toString().replaceFirst('Exception: ', '');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('İptal hatası: $msg')),
    );
  }
}

  // ------------------ DETAY SHEET ------------------
  void _openOrderDetail(Map<String, dynamic> o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;

        final id = (o['OrderID'] ?? o['orderID'] ?? '').toString();
        final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
        final customer = (o['CustomerName'] ?? o['customerName'] ?? '')
            .toString();
        final channel = (o['Channel'] ?? o['channel'] ?? '').toString();
        final sales = _asDouble(o['Sales'] ?? o['sales']).toStringAsFixed(2);
        final profit = _asDouble(o['Profit'] ?? o['profit']).toStringAsFixed(2);
        final note = (o['Note'] ?? o['note'] ?? '').toString();

        final pr = o['PaymentReceived'] ?? o['paymentReceived'];
        final bool paid = pr == true || pr == 1 || pr == '1' || pr == 'true';

        final dStr = (o['OrderDate'] ?? o['orderDate'] ?? '').toString();

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Container(
                  margin: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _bg1,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_bg1, _bg2],
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                                  const Text(
                                    'SİPARİŞ DETAYI',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        Flexible(
                          child: ListView(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                            children: [
                              _detailCard(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        color: _accent.withOpacity(0.12),
                                      ),
                                      child: const Icon(
                                        Icons.receipt_long_rounded,
                                        color: _accent,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Sipariş #$id',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            dStr,
                                            style: const TextStyle(
                                              color: Colors.black54,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    _badge(
                                      paid ? 'Ödendi' : 'Ödenmedi',
                                      paid
                                          ? _accent.withOpacity(0.10)
                                          : const Color(0xFFFFE5E5),
                                      paid ? _accent : const Color(0xFF7E1B1B),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              _detailCard(
                                child: Column(
                                  children: [
                                    _kv('Ürün', product),
                                    _kv(
                                      'Müşteri',
                                      customer.isEmpty ? '-' : customer,
                                    ),
                                    _kv(
                                      'Kanal',
                                      channel.isEmpty ? '-' : channel,
                                    ),
                                    _kv('Satış', sales),
                                    _kv('Kar', profit),
                                  ],
                                ),
                              ),

                              if (note.trim().isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _detailCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Not',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(note),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 14),

                              Row(
                                children: [
                                  Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF7E1B1B),
                                      side: const BorderSide(color: Color(0xFF7E1B1B)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      await _cancelOrder(o);
                                    },
                                    icon: const Icon(Icons.cancel_outlined),
                                    label: const Text('Siparişi İptal Et'),
                                  ),
                                ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _accent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      onPressed: () async {
                                        Navigator.pop(ctx);

                                        final dateRaw = o['OrderDate'] ?? o['orderDate'];
                                        final orderDate =
                                            DateTime.tryParse(dateRaw?.toString() ?? '') ?? DateTime.now();

                                        final changed = await Navigator.push<bool>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => NewOrderPage(
                                              initialDate: orderDate,
                                              isEdit: true,
                                              sale: o,
                                            ),
                                          ),
                                        );

                                        if (changed == true) {
                                          await _loadOrders();
                                        }
                                      },
                                      icon: const Icon(Icons.edit),
                                      label: const Text('Düzenle'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
      },
    );
  }

  Widget _detailCard({required Widget child}) {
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

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              k,
              style: const TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // ------------------ UTIL ------------------
  String _formatShortDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day/$month/$year';
  }

  String _formatNumber(double v) {
    final sign = v < 0 ? '-' : '';
    v = v.abs();
    final intPart = v.floor();
    final fracPart = ((v - intPart) * 100).round();
    String intStr = intPart.toString();
    final buf = StringBuffer();
    for (int i = 0; i < intStr.length; i++) {
      final idx = intStr.length - 1 - i;
      buf.write(intStr[idx]);
      if (i % 3 == 2 && idx != 0) buf.write('.');
    }
    final rev = buf.toString().split('').reversed.join();
    final fracStr = fracPart.toString().padLeft(2, '0');
    return '$sign$rev,$fracStr';
  }

  // ------------------ BUILD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SİPARİŞLER'),
        backgroundColor: _accent,
        actions: [
          IconButton(
            onPressed: _loadOrders,
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: _exportCsv,
            tooltip: 'Excel (CSV) Aktar',
            icon: const Icon(Icons.file_download),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bg1, _bg2],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            _buildTopSearchAndFilters(),
            _buildSummaryCards(),
            if (_selectedIds.isNotEmpty) _buildBulkActionsBarModern(),
            const SizedBox(height: 6),
            Expanded(child: _buildBodyModern()),
          ],
        ),
      ),
    );
  }
}
