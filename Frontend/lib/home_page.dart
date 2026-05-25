import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'warehouse_stock_page.dart';
import 'suppliers_page.dart';
import 'session.dart';
import 'payments_page.dart';
import 'report_page.dart';

import 'api.dart';
import 'login_page.dart';
import 'orders_calendar_page.dart';
import 'customers_page.dart';
import 'categories_page.dart';
import 'products_page.dart';
import 'orders_list_page.dart';

/// ------------------------------------------------------------
/// HOME WIDGET SEÇENEKLERİ
/// ------------------------------------------------------------
enum HomeWidgetOption {
  todayOrders,
  todayPayments,
  weekPayments,
  weekOrders,
  criticalStock,
}

extension HomeWidgetOptionX on HomeWidgetOption {
  String get label {
    switch (this) {
      case HomeWidgetOption.todayOrders:
        return 'Bugüne Ait Siparişler';
      case HomeWidgetOption.todayPayments:
        return 'Bugüne Ait Ödemeler';
      case HomeWidgetOption.weekPayments:
        return '1 Hafta İçindeki Ödemeler';
      case HomeWidgetOption.weekOrders:
        return '1 Hafta İçindeki Siparişler';
      case HomeWidgetOption.criticalStock:
        return 'Kritik Stoktaki Ürünler';
    }
  }

  IconData get icon {
    switch (this) {
      case HomeWidgetOption.todayOrders:
        return Icons.receipt_long_rounded;
      case HomeWidgetOption.todayPayments:
        return Icons.payment_outlined;
      case HomeWidgetOption.weekPayments:
        return Icons.payments_rounded;
      case HomeWidgetOption.weekOrders:
        return Icons.event_note_rounded;
      case HomeWidgetOption.criticalStock:
        return Icons.warning_amber_rounded;
    }
  }
}

/// ------------------------------------------------------------
/// HOME PAGE
/// ------------------------------------------------------------
class HomePage extends StatefulWidget {
  final String? userName;
  final String? email;
  final String? businessName;

  const HomePage({super.key, this.userName, this.email, this.businessName});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _paymentWarningRows = [];
  List<Map<String, dynamic>> _zeroStockWarningRows = [];
  List<Map<String, dynamic>> _warehouseWarningRows = [];

  // ---- THEME COLORS ----
  static const Color _accent = Color(0xFF315A67);
  static const Color _accent2 = Color(0xFF6A8B96);
  static const Color _bg1 = Color(0xFFEFF4F5);
  static const Color _bg2 = Color(0xFFD5E1E3);

  DateTime _selectedDate = _onlyDate(DateTime.now());
  static DateTime _onlyDate(DateTime d) => DateTime(d.year, d.month, d.day);

  // ---- ORDERS (SELECTED DAY) ----
  bool _ordersLoading = false;
  String? _ordersError;
  List<Map<String, dynamic>> _orders = [];

  // ---- PAYMENTS (SELECTED DAY) ----
  bool _paymentsLoading = false;
  String? _paymentsError;
  List<Map<String, dynamic>> _paymentsToday = [];

  // ---- SUMMARY (SELECTED DAY) ----
  double _todaySales = 0;
  double _todayProfit = 0;
  double _todayPaymentsTotal = 0;

  // ---- CUSTOMIZE OPTION (RIGHT SIDE CONTENT) ----
  HomeWidgetOption _homeOption = HomeWidgetOption.todayOrders;

  // ---- WEEK DATA (OPTIONAL) ----
  bool _weekLoading = false;
  String? _weekError;
  List<Map<String, dynamic>> _weekOrders = [];
  List<Map<String, dynamic>> _weekPayments = [];

  @override
  void initState() {
    super.initState();
    _refreshDay();
    _loadOptionData(); // initial option load
    _loadWarningRows();
  }

  Future<void> _refreshDay() async {
    await Future.wait([_loadOrdersForDate(), _loadPaymentsForDate()]);
  }

  /// Seçili option’a göre gerekli datayı yükle
  Future<void> _loadOptionData() async {
    switch (_homeOption) {
      case HomeWidgetOption.todayOrders:
        // zaten _orders ile geliyor, gerek yok
        return;
      case HomeWidgetOption.todayPayments:
        // zaten _paymentsToday ile geliyor, gerek yok
        return;
      case HomeWidgetOption.weekOrders:
        await _loadWeekOrders();
        return;
      case HomeWidgetOption.weekPayments:
        await _loadWeekPayments();
        return;
      case HomeWidgetOption.criticalStock:
        // sayfada liste göstereceğiz (popup değil), bu yüzden burada çekiyoruz
        await _loadCriticalStockForHome();
        return;
    }
  }

  Future<void> _loadWarningRows() async {
    final results = await Future.wait([
      Api.fetchPaymentWarnings(),
      Api.fetchZeroStockWarnings(),
      Api.fetchWarehouseWarnings(),
    ]);

    if (!mounted) return;

    setState(() {
      _paymentWarningRows = List<Map<String, dynamic>>.from(results[0]);
      _zeroStockWarningRows = List<Map<String, dynamic>>.from(results[1]);
      _warehouseWarningRows = List<Map<String, dynamic>>.from(results[2]);
    });
  }

  /// Sol paneldeki kutuya tıklanınca stok detay popup’ı aç
  Future<void> _openStockDetail(String metric, String title) async {
    try {
      final rows = await Api.fetchStockByCategory(metric);
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _StockDetailBottomSheet(title: title, rows: rows),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Veri alınamadı: $e')));
    }
  }

  Future<void> _openCriticalStock() async {
    try {
      final rows = await Api.fetchCriticalStockProducts();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            _CriticalStockBottomSheet(title: 'Kritik Stok', rows: rows),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Veri alınamadı: $e')));
    }
  }

  Future<void> _openPaymentWarnings() async {
    try {
      final rows = await Api.fetchPaymentWarnings();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            _PaymentWarningsBottomSheet(title: 'Ödeme Uyarıları', rows: rows),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Veri alınamadı: $e')));
    }
  }

  Future<void> _openWarehouseWarnings() async {
    try {
      await _loadWarningRows();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _WarehouseWarningsBottomSheet(
          title: 'Depo Uyarıları',
          rows: _warehouseWarningRows,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Veri alınamadı: $e')));
    }
  }

  Future<void> _openZeroStockWarnings() async {
    try {
      await _loadWarningRows();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _ZeroStockWarningsBottomSheet(
          title: 'Stok Uyarıları',
          rows: _zeroStockWarningRows,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Veri alınamadı: $e')));
    }
  }

  String _formatDateUi(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day/$month/$year';
  }

  String _formatDateIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  // -------------------- ORDERS (SELECTED DAY) --------------------
  Future<void> _loadOrdersForDate() async {
    setState(() {
      _ordersLoading = true;
      _ordersError = null;
    });

    try {
      final iso = _formatDateIso(_selectedDate);
      final data = await Api.fetchSalesByDateIso(iso);
      if (!mounted) return;

      double salesSum = 0;
      double profitSum = 0;
      for (final o in data) {
        salesSum += _asDouble(o['Sales'] ?? o['sales']);
        profitSum += _asDouble(o['Profit'] ?? o['profit']);
      }

      setState(() {
        _orders = data;
        _todaySales = salesSum;
        _todayProfit = profitSum;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ordersError = e.toString();
        _orders = [];
        _todaySales = 0;
        _todayProfit = 0;
      });
    } finally {
      if (mounted) setState(() => _ordersLoading = false);
    }
  }

  // -------------------- PAYMENTS (SELECTED DAY) --------------------
  Future<void> _loadPaymentsForDate() async {
    setState(() {
      _paymentsLoading = true;
      _paymentsError = null;
    });

    try {
      final iso = _formatDateIso(_selectedDate);

      final pending = await Api.fetchPendingPayments();
      final done = await Api.fetchDonePayments();

      final all = <Map<String, dynamic>>[
        ...List<Map<String, dynamic>>.from(pending),
        ...List<Map<String, dynamic>>.from(done),
      ];

      bool sameDayIso(String? v) {
        if (v == null || v.isEmpty) return false;
        final d = DateTime.tryParse(v);
        if (d == null) return false;
        final only = _onlyDate(d.toLocal());
        return _formatDateIso(only) == iso;
      }

      final today = all.where((p) {
        final dt = (p['paymentDate'] ?? p['PaymentDate'])?.toString();
        return sameDayIso(dt);
      }).toList();

      double total = 0;
      for (final p in today) {
        total += _asDouble(p['amount'] ?? p['Amount']);
      }

      today.sort((a, b) {
        final aa = _asDouble(a['amount'] ?? a['Amount']);
        final bb = _asDouble(b['amount'] ?? b['Amount']);
        return bb.compareTo(aa);
      });

      if (!mounted) return;
      setState(() {
        _paymentsToday = today;
        _todayPaymentsTotal = total;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _paymentsError = e.toString();
        _paymentsToday = [];
        _todayPaymentsTotal = 0;
      });
    } finally {
      if (mounted) setState(() => _paymentsLoading = false);
    }
  }

  // -------------------- WEEK HELPERS --------------------
  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  bool _isBetweenInclusive(DateTime value, DateTime start, DateTime end) {
    return !value.isBefore(start) && !value.isAfter(end);
  }

  Future<void> _loadWeekOrders() async {
    setState(() {
      _weekLoading = true;
      _weekError = null;
      _weekOrders = [];
    });

    try {
      // Seçili tarihten geriye 7 gün (seçili gün dahil)
      final startDay = _onlyDate(
        _selectedDate.subtract(const Duration(days: 6)),
      );
      final endDay = _onlyDate(_selectedDate);

      final List<Map<String, dynamic>> merged = [];

      // 7 gün tek tek /api/sales/by-date çağır
      for (
        DateTime d = startDay;
        !d.isAfter(endDay);
        d = d.add(const Duration(days: 1))
      ) {
        final iso = _formatDateIso(d);

        // tek bir gün patlarsa tüm haftayı düşürmeyelim
        try {
          final dayRows = await Api.fetchSalesByDateIso(iso);
          merged.addAll(dayRows);
        } catch (_) {
          // İstersen burada log basabilirsin:
          // debugPrint("Week orders day failed: $iso => $_");
        }
      }

      // Satışa göre büyükten küçüğe sırala
      merged.sort((a, b) {
        final aa = _asDouble(a['Sales'] ?? a['sales']);
        final bb = _asDouble(b['Sales'] ?? b['sales']);
        return bb.compareTo(aa);
      });

      if (!mounted) return;
      setState(() => _weekOrders = merged);
    } catch (e) {
      if (!mounted) return;
      setState(() => _weekError = e.toString());
    } finally {
      if (mounted) setState(() => _weekLoading = false);
    }
  }

  Future<void> _loadWeekPayments() async {
    setState(() {
      _weekLoading = true;
      _weekError = null;
      _weekPayments = [];
    });

    try {
      final DateTime start = _startOfDay(
        _selectedDate.subtract(const Duration(days: 6)),
      );
      final DateTime end = _endOfDay(_selectedDate);

      final pending = await Api.fetchPendingPayments();
      final done = await Api.fetchDonePayments();

      final all = <Map<String, dynamic>>[
        ...List<Map<String, dynamic>>.from(pending),
        ...List<Map<String, dynamic>>.from(done),
      ];

      DateTime? parsePaymentDate(Map<String, dynamic> p) {
        final raw = (p['paymentDate'] ?? p['PaymentDate'])?.toString();
        if (raw == null || raw.trim().isEmpty) return null;
        final d = DateTime.tryParse(raw);
        return d?.toLocal();
      }

      final weekPayments = all.where((p) {
        final d = parsePaymentDate(p);
        if (d == null) return false;
        return _isBetweenInclusive(d, start, end); // mevcut fonksiyon
      }).toList();

      weekPayments.sort((a, b) {
        final aa = _asDouble(a['amount'] ?? a['Amount']);
        final bb = _asDouble(b['amount'] ?? b['Amount']);
        return bb.compareTo(aa);
      });

      if (!mounted) return;
      setState(() => _weekPayments = weekPayments);
    } catch (e) {
      if (!mounted) return;
      setState(() => _weekError = e.toString());
    } finally {
      if (mounted) setState(() => _weekLoading = false);
    }
  }

  // -------------------- CRITICAL STOCK ON HOME --------------------
  bool _criticalHomeLoading = false;
  String? _criticalHomeError;
  List<Map<String, dynamic>> _criticalHomeRows = [];

  Future<void> _loadCriticalStockForHome() async {
    setState(() {
      _criticalHomeLoading = true;
      _criticalHomeError = null;
      _criticalHomeRows = [];
    });

    try {
      final rows = await Api.fetchCriticalStockProducts();
      if (!mounted) return;
      setState(() => _criticalHomeRows = rows);
    } catch (e) {
      if (!mounted) return;
      setState(() => _criticalHomeError = e.toString());
    } finally {
      if (mounted) setState(() => _criticalHomeLoading = false);
    }
  }

  // -------------------- CUSTOMIZE POPUP --------------------
  Future<void> _openHomeCustomize() async {
    final selected = await showDialog<HomeWidgetOption>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => HomeCustomizeDialog(
        initial: _homeOption,
        accent: _accent,
        accent2: _accent2,
      ),
    );

    if (selected != null && selected != _homeOption) {
      setState(() => _homeOption = selected);
      await _loadOptionData();
    }
  }

  void _changeDay(int delta) {
    setState(() {
      _selectedDate = _onlyDate(_selectedDate.add(Duration(days: delta)));
    });
    _refreshDay();
    _loadOptionData();
  }

  Future<void> _pickDate() async {
    DateTime tempDate = _selectedDate;

    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: false,
      builder: (ctx) {
        return SafeArea(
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
                                'TARİH SEÇ',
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
                    SizedBox(
                      height: 220,
                      child: CupertinoDatePicker(
                        mode: CupertinoDatePickerMode.date,
                        initialDateTime: _selectedDate,
                        maximumDate: DateTime(2100),
                        minimumDate: DateTime(2000),
                        onDateTimeChanged: (d) => tempDate = d,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(tempDate),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Seç'),
                        ),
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

    if (picked != null) {
      setState(() => _selectedDate = _onlyDate(picked));
      _refreshDay();
      _loadOptionData();
    }
  }

  // -------------------- ORDERS MINI LIST (TODAY) --------------------
  Widget _buildOrdersMiniList() {
    if (_ordersLoading) return const Center(child: CircularProgressIndicator());
    if (_ordersError != null) {
      return Center(
        child: Text(
          'Hata: $_ordersError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_orders.isEmpty) {
      return const _EmptyState(
        title: "Kayıt bulunamadı",
        icon: Icons.assignment_outlined,
      );
    }

    return ListView.builder(
      itemCount: _orders.length,
      itemBuilder: (context, index) {
        final o = _orders[index];
        final orderId = o['OrderID'] ?? o['orderID'];
        final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
        final salesVal = _asDouble(o['Sales'] ?? o['sales']);
        final profitVal = _asDouble(o['Profit'] ?? o['profit']);

        final paymentRaw = o['PaymentReceived'] ?? o['paymentReceived'];
        final bool paid =
            paymentRaw == true || paymentRaw == 1 || paymentRaw == '1';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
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
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: paid ? Colors.green : const Color(0xFF7E1B1B),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sipariş #$orderId',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          product.isEmpty ? '-' : product,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatMoney(salesVal),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kar: ${_formatMoney(profitVal)}',
                        style: const TextStyle(
                          fontSize: 12,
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
        );
      },
    );
  }

  // -------------------- PAYMENTS MINI LIST (TODAY) --------------------
  Widget _buildPaymentsMiniList() {
    if (_paymentsLoading)
      return const Center(child: CircularProgressIndicator());
    if (_paymentsError != null) {
      return Center(
        child: Text(
          'Hata: $_paymentsError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_paymentsToday.isEmpty) {
      return const _EmptyState(
        title: "Kayıt bulunamadı",
        icon: Icons.payment_outlined,
      );
    }

    return ListView.builder(
      itemCount: _paymentsToday.length,
      itemBuilder: (context, index) {
        final p = _paymentsToday[index];
        final desc = (p["description"] ?? p["Description"] ?? "").toString();
        final type = (p["paymentType"] ?? p["PaymentType"] ?? "").toString();
        final method = (p["paymentMethod"] ?? p["PaymentMethod"] ?? "")
            .toString();
        final amount = _asDouble(p["amount"] ?? p["Amount"]);
        final isDone = (p["isDone"] ?? p["IsDone"]) == true;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          desc.isEmpty ? '-' : desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _formatMoney(amount),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: isDone ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _miniPill(
                        type.isEmpty ? '—' : type,
                        bg: const Color(0xFFE7F1FF),
                        fg: Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          method.isEmpty ? '—' : method,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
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
      },
    );
  }

  // -------------------- WEEK LISTS --------------------
  Widget _buildWeekOrdersList() {
    if (_weekLoading) return const Center(child: CircularProgressIndicator());
    if (_weekError != null) {
      return Center(
        child: Text(
          'Hata: $_weekError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_weekOrders.isEmpty) {
      return const _EmptyState(
        title: "Kayıt bulunamadı",
        icon: Icons.event_note_rounded,
      );
    }

    // Basit gösterim: sipariş id + ürün + satış
    return ListView.builder(
      itemCount: _weekOrders.length,
      itemBuilder: (context, index) {
        final o = _weekOrders[index];
        final orderId = o['OrderID'] ?? o['orderID'];
        final product = (o['ProductName'] ?? o['productName'] ?? '').toString();
        final salesVal = _asDouble(o['Sales'] ?? o['sales']);
        return ListTile(
          leading: const Icon(Icons.receipt_long_rounded),
          title: Text(
            'Sipariş #$orderId',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            product.isEmpty ? '-' : product,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            _formatMoney(salesVal),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        );
      },
    );
  }

  Widget _buildWeekPaymentsList() {
    if (_weekLoading) return const Center(child: CircularProgressIndicator());
    if (_weekError != null) {
      return Center(
        child: Text(
          'Hata: $_weekError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_weekPayments.isEmpty) {
      return const _EmptyState(
        title: "Kayıt bulunamadı",
        icon: Icons.payments_rounded,
      );
    }

    return ListView.builder(
      itemCount: _weekPayments.length,
      itemBuilder: (context, index) {
        final p = _weekPayments[index];
        final desc = (p["description"] ?? p["Description"] ?? "").toString();
        final amount = _asDouble(p["amount"] ?? p["Amount"]);
        return ListTile(
          leading: const Icon(Icons.payments_rounded),
          title: Text(
            desc.isEmpty ? '-' : desc,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            _formatMoney(amount),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        );
      },
    );
  }

  Widget _buildCriticalStockHomeList() {
    if (_criticalHomeLoading)
      return const Center(child: CircularProgressIndicator());
    if (_criticalHomeError != null) {
      return Center(
        child: Text(
          'Hata: $_criticalHomeError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_criticalHomeRows.isEmpty) {
      return const _EmptyState(
        title: "Kritik stokta ürün yok.",
        icon: Icons.warning_amber_rounded,
      );
    }

    return ListView.builder(
      itemCount: _criticalHomeRows.length,
      itemBuilder: (context, index) {
        final row = _criticalHomeRows[index];
        final category = (row['categoryName'] ?? '').toString();
        final product = (row['productName'] ?? '').toString();
        final stock = row['stockQty'];
        final critical = row['criticalStock'];

        String fmt(dynamic v) {
          if (v == null) return '0,00';
          if (v is num) return v.toStringAsFixed(2).replaceAll('.', ',');
          final n = num.tryParse(v.toString());
          if (n == null) return v.toString();
          return n.toStringAsFixed(2).replaceAll('.', ',');
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.red.shade200, width: 1.2),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.red),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Stok: ${fmt(stock)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Kritik: ${fmt(critical)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------- OPTION BASED RIGHT CARD --------------------
  Widget _buildOptionCard() {
    switch (_homeOption) {
      case HomeWidgetOption.todayOrders:
        return _HomePanelCard(
          title: "Bugüne Ait Siparişler (${_orders.length})",
          trailing: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersListPage()),
            ),
            child: const Text('Tümünü Gör'),
          ),
          child: SizedBox(height: 320, child: _buildOrdersMiniList()),
        );

      case HomeWidgetOption.todayPayments:
        return _HomePanelCard(
          title: "Bugüne Ait Ödemeler (${_paymentsToday.length})",
          trailing: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaymentsPage()),
            ),
            child: const Text('Tümünü Gör'),
          ),
          child: SizedBox(height: 320, child: _buildPaymentsMiniList()),
        );

      case HomeWidgetOption.weekOrders:
        return _HomePanelCard(
          title: "1 Hafta İçindeki Siparişler (${_weekOrders.length})",
          trailing: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersListPage()),
            ),
            child: const Text('Tümünü Gör'),
          ),
          child: SizedBox(height: 340, child: _buildWeekOrdersList()),
        );

      case HomeWidgetOption.weekPayments:
        return _HomePanelCard(
          title: "1 Hafta İçindeki Ödemeler (${_weekPayments.length})",
          trailing: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaymentsPage()),
            ),
            child: const Text('Tümünü Gör'),
          ),
          child: SizedBox(height: 340, child: _buildWeekPaymentsList()),
        );

      case HomeWidgetOption.criticalStock:
        return _HomePanelCard(
          title: "Kritik Stoktaki Ürünler (${_criticalHomeRows.length})",
          trailing: TextButton(
            onPressed: _openCriticalStock,
            child: const Text('Detay'),
          ),
          child: SizedBox(height: 340, child: _buildCriticalStockHomeList()),
        );
    }
  }

  Widget _miniPill(String text, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.w800, color: fg, fontSize: 12),
      ),
    );
  }

  String _formatMoney(double v) {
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

    return '$sign$rev,$fracStr TL';
  }

  // -------------------- BUILD --------------------
  @override
  Widget build(BuildContext context) {
    final userName = widget.userName?.trim().isNotEmpty == true
        ? widget.userName!
        : "Kullanıcı";
    final businessName = widget.businessName?.trim().isNotEmpty == true
        ? widget.businessName!
        : "";

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anasayfa'),
        backgroundColor: _accent,
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: () async {
              await _refreshDay();
              await _loadOptionData();
              await _loadWarningRows();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      // -------------------------------------------------------------------
      // DRAWER (SENDE ZATEN VAR)
      // -------------------------------------------------------------------
      drawer: Drawer(
        backgroundColor: _accent,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.assignment,
                        size: 48,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Hoşgeldiniz, $userName',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(color: Colors.white38, height: 30),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _menuItem(Icons.home, "Anasayfa", () {}),
                    _menuItem(Icons.calendar_month, "Siparişler Takvim", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrdersCalendarPage(),
                        ),
                      );
                    }),
                    _menuItem(Icons.list_alt, "Siparişler Liste", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrdersListPage(),
                        ),
                      );
                    }),
                    _menuItem(Icons.payment, "Ödemeler", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PaymentsPage()),
                      );
                    }),
                    _menuItem(Icons.category, "Kategoriler", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CategoriesPage(),
                        ),
                      );
                    }),
                    _menuItem(Icons.inventory_2, "Ürünler", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProductsPage()),
                      );
                    }),
                    _menuItem(Icons.people, "Müşteriler", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomersPage(),
                        ),
                      );
                    }),
                    _menuItem(Icons.local_shipping, "Tedarikçiler", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SuppliersPage(),
                        ),
                      );
                    }),
                    _menuItem(Icons.warehouse_rounded, "Depo Stok Kontrol", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WarehouseStockPage(
                            userName: widget.userName,
                            email: widget.email,
                            businessName: widget.businessName,
                          ),
                        ),
                      );
                    }),
                    _menuItem(Icons.bar_chart, "Raporlar", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ReportsPage()),
                      );
                    }),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.white),
                title: const Text(
                  'Çıkış',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await Session.clear();

                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.only(left: 20, bottom: 10),
                child: Text("5.9_2", style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ),

      // -------------------------------------------------------------------
      // BODY
      // -------------------------------------------------------------------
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
          child: Column(
            children: [
              // ÜST HEADER
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1400),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _todayHeaderCard(businessName, userName),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: TextButton.icon(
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
                            onPressed: _openHomeCustomize, // ✅ POPUP AÇ
                            icon: const Icon(Icons.settings),
                            label: const Text('Özelleştir'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ANA LAYOUT
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1400),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final bool narrow = c.maxWidth < 980;

                        final leftPanels = Column(
                          children: [
                            _SystemSummarySidePanel(
                              onTapStockQty: () =>
                                  _openStockDetail('quantity', 'Stok Adedi'),
                              onTapStockValue: () =>
                                  _openStockDetail('value', 'Stok Değeri'),
                              onTapCriticalStock: _openCriticalStock,
                              onGear: _openHomeCustomize,
                            ),
                            const SizedBox(height: 12),
                            _WarningsSidePanel(
                              paymentWarningCount: _paymentWarningRows.length,
                              zeroStockWarningCount:
                                  _zeroStockWarningRows.length,
                              warehouseWarningCount:
                                  _warehouseWarningRows.length,
                              onTapPaymentWarnings: _openPaymentWarnings,
                              onTapStockWarnings: _openZeroStockWarnings,
                              onTapWarehouseWarnings: _openWarehouseWarnings,
                            ),
                          ],
                        );

                        final rightContent = SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: Column(
                            children: [
                              _HomePanelCard(
                                title: "Gün Özeti",
                                child: Column(
                                  children: [
                                    const SizedBox(height: 10),
                                    _dateSelectorRow(),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        SizedBox(
                                          width: 280,
                                          child: _miniStatCard(
                                            title: 'Sipariş',
                                            value: _orders.length.toString(),
                                            icon: Icons.receipt_long_rounded,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 280,
                                          child: _miniStatCard(
                                            title: 'Satış',
                                            value: _formatMoney(_todaySales),
                                            icon: Icons.payments_outlined,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 280,
                                          child: _miniStatCard(
                                            title: 'Kar',
                                            value: _formatMoney(_todayProfit),
                                            icon: Icons.trending_up_rounded,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 280,
                                          child: _miniStatCard(
                                            title: 'Ödeme',
                                            value: _formatMoney(
                                              _todayPaymentsTotal,
                                            ),
                                            icon: Icons
                                                .account_balance_wallet_outlined,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              /// ✅ SAĞ TARAFTA TEK BÜYÜK KART:
                              /// seçili option’a göre değişiyor
                              _buildOptionCard(),
                              const SizedBox(height: 20),
                            ],
                          ),
                        );

                        if (narrow) {
                          return Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: SingleChildScrollView(child: leftPanels),
                              ),
                              const SizedBox(height: 10),
                              Expanded(child: rightContent),
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 0, 12),
                              child: SizedBox(
                                width: 280,
                                child: SingleChildScrollView(child: leftPanels),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: rightContent),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ Header kart
  Widget _todayHeaderCard(String businessName, String userName) {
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
            child: const Icon(Icons.home_rounded, color: _accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (businessName.trim().isEmpty) ? 'İşletme' : businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Merhaba, $userName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateSelectorRow() {
    return Row(
      children: [
        IconButton(
          onPressed: () => _changeDay(-1),
          icon: const Icon(Icons.arrow_back_ios),
          color: _accent,
        ),
        Expanded(
          child: GestureDetector(
            onTap: _pickDate,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: Text(
                _formatDateUi(_selectedDate),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: () => _changeDay(1),
          icon: const Icon(Icons.arrow_forward_ios),
          color: _accent,
        ),
        IconButton(
          onPressed: () async {
            await _refreshDay();
            await _loadOptionData();
          },
          icon: const Icon(Icons.refresh),
          color: _accent,
        ),
      ],
    );
  }

  Widget _miniStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _accent.withOpacity(0.12),
            ),
            child: Icon(icon, color: _accent, size: 18),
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
                    fontSize: 13,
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

  // Menü butonları
  Widget _menuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pop(context);

        if (title == "Siparişler Takvim") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrdersCalendarPage()),
          );
        } else if (title == "Siparişler Liste") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrdersListPage()),
          );
        } else if (title == "Müşteriler") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CustomersPage()),
          );
        } else if (title == "Kategoriler") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CategoriesPage()),
          );
        } else if (title == "Ürünler") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProductsPage()),
          );
        } else if (title == "Ödemeler") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PaymentsPage()),
          );
        } else if (title == "Tedarikçiler") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SuppliersPage()),
          );
        } else if (title == "Depo Stok Kontrol") {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => WarehouseStockPage(
                userName: widget.userName,
                email: widget.email,
                businessName: widget.businessName,
              ),
            ),
          );
        } else {
          onTap();
        }
      },
    );
  }

  void _go(String name) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$name açılıyor...')));
  }
}

/// ------------------------------------------------------------
/// POPUP: ANASAYFA SEÇENEKLERİ (GÖRSELİNE BENZER)
/// ------------------------------------------------------------
class HomeCustomizeDialog extends StatefulWidget {
  final HomeWidgetOption initial;
  final Color accent;
  final Color accent2;

  const HomeCustomizeDialog({
    super.key,
    required this.initial,
    required this.accent,
    required this.accent2,
  });

  @override
  State<HomeCustomizeDialog> createState() => _HomeCustomizeDialogState();
}

class _HomeCustomizeDialogState extends State<HomeCustomizeDialog> {
  late HomeWidgetOption _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final options = HomeWidgetOption.values;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Anasayfa Seçenekleri',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                ...options.map((o) {
                  return RadioListTile<HomeWidgetOption>(
                    value: o,
                    groupValue: _selected,
                    onChanged: (v) => setState(() => _selected = v!),
                    title: Text(
                      o.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    secondary: Icon(o.icon, color: widget.accent),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  );
                }),
                const SizedBox(height: 6),

                // Kaydet butonu (gradient)
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [widget.accent, widget.accent2],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(_selected),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.save_rounded, color: Colors.white),
                      label: const Text(
                        'Kaydet',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ------------------------------------------------------------
/// SOL PANEL: Sistem Özeti (dikey, modern, altı çizgisiz)
/// ------------------------------------------------------------
class _SystemSummarySidePanel extends StatelessWidget {
  final VoidCallback onGear;
  final VoidCallback onTapStockQty;
  final VoidCallback onTapStockValue;
  final VoidCallback onTapCriticalStock;

  const _SystemSummarySidePanel({
    required this.onGear,
    required this.onTapStockQty,
    required this.onTapStockValue,
    required this.onTapCriticalStock,
  });

  @override
  Widget build(BuildContext context) {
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
          _SectionHeader(
            title: 'Sistem Özeti',
            trailing: InkWell(
              onTap: onGear,
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.settings_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),
          _SideMetricCard(
            title: 'Stok Adedi',
            icon: Icons.inventory_2_outlined,
            onTap: onTapStockQty,
          ),
          const SizedBox(height: 10),
          _SideMetricCard(
            title: 'Stok Değeri',
            icon: Icons.account_balance_wallet_outlined,
            onTap: onTapStockValue,
          ),
          const SizedBox(height: 10),
          _SideMetricCard(
            title: 'Kritik Stok',
            icon: Icons.warning_amber_rounded,
            onTap: onTapCriticalStock,
            isCritical: true,
          ),
        ],
      ),
    );
  }
}

class _WarningsSidePanel extends StatelessWidget {
  final int paymentWarningCount;
  final VoidCallback onTapPaymentWarnings;
  final int zeroStockWarningCount;
  final VoidCallback onTapStockWarnings;
  final int warehouseWarningCount;
  final VoidCallback onTapWarehouseWarnings;

  const _WarningsSidePanel({
    required this.paymentWarningCount,
    required this.onTapPaymentWarnings,
    required this.zeroStockWarningCount,
    required this.onTapStockWarnings,
    required this.warehouseWarningCount,
    required this.onTapWarehouseWarnings,
  });

  @override
  Widget build(BuildContext context) {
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
          const _SectionHeader(
            title: 'Uyarılar',
            leadingIcon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 10),
          _SideMetricCard(
            title: 'Ödemeler ($paymentWarningCount)',
            icon: Icons.warning_amber_rounded,
            onTap: onTapPaymentWarnings,
            isCritical: true,
          ),
          const SizedBox(height: 10),
          _SideMetricCard(
            title: 'Stok ($zeroStockWarningCount)',
            icon: Icons.inventory_2_outlined,
            onTap: onTapStockWarnings,
          ),
          const SizedBox(height: 10),
          _SideMetricCard(
            title: 'Depo ($warehouseWarningCount)',
            icon: Icons.warehouse_rounded,
            onTap: onTapWarehouseWarnings,
            isCritical: true,
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData? leadingIcon;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.leadingIcon, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
      ),
      child: Row(
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _SideMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final bool isCritical;

  const _SideMetricCard({
    required this.title,
    this.value = '', // ✅ BURASI DEĞİŞTİ
    required this.icon,
    required this.onTap,
    this.isCritical = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = isCritical
        ? const Color(0xFFB3261E)
        : const Color(0xFF315A67);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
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
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}

/// ------------------------------------------------------------
/// PANEL KARTI + EMPTY STATE + BOTTOMSHEETS (SENİN KODUNLA AYNI)
/// ------------------------------------------------------------
class _HomePanelCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _HomePanelCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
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
                if (trailing != null) trailing!,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final IconData icon;
  const _EmptyState({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 44, color: Colors.black26),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// AŞAĞIDAKİ 2 BOTTOMSHEET SINIFINI SENİN KODUNDAN AYNI BIRAKTIM.
/// (İstersen görselini daha modern hale de getiririz)
/// ------------------------------------------------------------
class _StockDetailBottomSheet extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _StockDetailBottomSheet({required this.title, required this.rows});

  String _formatNumber(dynamic v) {
    if (v == null) return '0,00';
    if (v is num) return v.toStringAsFixed(2).replaceAll('.', ',');
    final parsed = num.tryParse(v.toString());
    if (parsed == null) return v.toString();
    return parsed.toStringAsFixed(2).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFD5E1E3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 400,
                child: rows.isEmpty
                    ? const Center(child: Text('Kayıt bulunamadı.'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final name = (row['categoryName'] ?? '').toString();
                          final value = row['value'];
                          final valueStr = _formatNumber(value);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      name,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 130,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    valueStr,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF315A67),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CriticalStockBottomSheet extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _CriticalStockBottomSheet({required this.title, required this.rows});

  String _formatNumber(dynamic v) {
    if (v == null) return '0,00';
    if (v is num) return v.toStringAsFixed(2).replaceAll('.', ',');
    final parsed = num.tryParse(v.toString());
    if (parsed == null) return v.toString();
    return parsed.toStringAsFixed(2).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFD5E1E3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 400,
                child: rows.isEmpty
                    ? const Center(child: Text('Kritik stokta ürün yok.'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final category = (row['categoryName'] ?? '')
                              .toString();
                          final product = (row['productName'] ?? '').toString();
                          final stock = row['stockQty'];
                          final critical = row['criticalStock'];

                          final stockStr = _formatNumber(stock);
                          final criticalStr = _formatNumber(critical);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.red.shade300,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          category,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        //const SizedBox(height: 4),
                                        Text(
                                          product,
                                          style: const TextStyle(fontSize: 15),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Stok: $stockStr',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Kritik: $criticalStr',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF315A67),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentWarningsBottomSheet extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _PaymentWarningsBottomSheet({required this.title, required this.rows});

  String _formatAmount(dynamic v) {
    if (v == null) return '0,00 TL';
    if (v is num) {
      return '${v.toStringAsFixed(2).replaceAll('.', ',')} TL';
    }
    final parsed = num.tryParse(v.toString());
    if (parsed == null) return v.toString();
    return '${parsed.toStringAsFixed(2).replaceAll('.', ',')} TL';
  }

  String _formatDate(dynamic v) {
    if (v == null) return '-';
    final d = DateTime.tryParse(v.toString());
    if (d == null) return v.toString();

    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day.$month.$year';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFD5E1E3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 400,
                child: rows.isEmpty
                    ? const Center(child: Text('Ödeme uyarısı bulunamadı.'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];

                          final paymentType = (row['paymentType'] ?? '-')
                              .toString();
                          final description = (row['description'] ?? '-')
                              .toString();
                          final paymentMethod = (row['paymentMethod'] ?? '-')
                              .toString();
                          final amount = _formatAmount(row['amount']);
                          final paymentDate = _formatDate(row['paymentDate']);
                          final daysPassed = (row['daysPassed'] ?? '-')
                              .toString();

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: paymentType == 'Verilecek'
                                      ? Colors.red.shade200
                                      : Colors.blue.shade200,
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$paymentType - $amount',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text('Açıklama: $description'),
                                  Text('Ödeme yöntemi: $paymentMethod'),
                                  Text('Tarih: $paymentDate'),
                                  Text('$daysPassed gündür bekliyor'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF315A67),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZeroStockWarningsBottomSheet extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _ZeroStockWarningsBottomSheet({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFD5E1E3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 400,
                child: rows.isEmpty
                    ? const Center(child: Text('Stoğu biten ürün yok.'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];

                          final name = (row['name'] ?? '-').toString();
                          final productCode = (row['productCode'] ?? '-')
                              .toString();
                          final barcode = (row['barcode'] ?? '-').toString();

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.red.shade200,
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text('Ürün kodu: $productCode'),
                                  Text('Barkod: $barcode'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF315A67),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WarehouseWarningsBottomSheet extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _WarehouseWarningsBottomSheet({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFD5E1E3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 400,
                child: rows.isEmpty
                    ? const Center(child: Text('Depo uyarısı bulunamadı.'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];

                          final warehouseName = (row['warehouseName'] ?? '-')
                              .toString();
                          final warehouseCode = (row['warehouseCode'] ?? '-')
                              .toString();
                          final productName = (row['productName'] ?? '-')
                              .toString();
                          final productCode = (row['productCode'] ?? '-')
                              .toString();
                          final barcode = (row['barcode'] ?? '-').toString();

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.shade200,
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    warehouseName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Depo kodu: $warehouseCode'),
                                  Text('Ürün: $productName'),
                                  Text('Ürün kodu: $productCode'),
                                  Text('Barkod: $barcode'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF315A67),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
