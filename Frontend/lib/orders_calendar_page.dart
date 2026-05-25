import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'api.dart';
import 'new_order_page.dart';

class OrdersCalendarPage extends StatefulWidget {
  const OrdersCalendarPage({super.key});

  @override
  State<OrdersCalendarPage> createState() => _OrdersCalendarPageState();
}

class _OrdersCalendarPageState extends State<OrdersCalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  bool _loading = false;
  String? _error;

  final Map<DateTime, List<Map<String, dynamic>>> _byDay = {};

  List<Map<String, dynamic>> get _selectedOrders =>
      _byDay[DateUtils.dateOnly(_selectedDate)] ?? const [];

  static DateTime _dOnly(DateTime d) => DateUtils.dateOnly(d);

  @override
  void initState() {
    super.initState();
    _loadMonth();
  }

  bool _isPaid(Map<String, dynamic> o) {
    final pr = o['PaymentReceived'] ?? o['paymentReceived'];
    return pr == true || pr == 1 || pr == '1' || pr == 'true';
  }

  double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '.')) ?? 0;
  }

  String _formatMoney(double v) {
    final sign = v < 0 ? '-' : '';
    v = v.abs();
    final intPart = v.floor();
    final fracPart = ((v - intPart) * 100).round();
    final s = intPart.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - 1 - i;
      buf.write(s[idx]);
      if (i % 3 == 2 && idx != 0) buf.write('.');
    }
    final rev = buf.toString().split('').reversed.join();
    return '$sign$rev,${fracPart.toString().padLeft(2, '0')}';
  }

  String _monthTitle(DateTime m) {
    const monthsTr = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return '${monthsTr[m.month - 1]} ${m.year}';
  }

  String _dayLabel(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  Future<void> _loadMonth() async {
    setState(() {
      _loading = true;
      _error = null;
      _byDay.clear();
    });

    try {
      final rows = await Api.fetchSales();
      final all = List<Map<String, dynamic>>.from(rows);

      final start = DateTime(_month.year, _month.month, 1);
      final end = DateTime(
        _month.year,
        _month.month + 1,
        1,
      ).subtract(const Duration(days: 1));

      for (final o in all) {
        final dStr = o['OrderDate'] ?? o['orderDate'];
        if (dStr == null) continue;
        final parsed = DateTime.tryParse(dStr.toString());
        if (parsed == null) continue;

        final day = _dOnly(parsed.toLocal());

        if (day.isBefore(_dOnly(start)) || day.isAfter(_dOnly(end))) continue;
        _byDay.putIfAbsent(day, () => []).add(o);
      }

      final sel = _dOnly(_selectedDate);
      final selMonth = DateTime(sel.year, sel.month, 1);
      if (selMonth.year != _month.year || selMonth.month != _month.month) {
        _selectedDate = _dOnly(_month);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _prevMonth() {
    setState(() => _month = DateTime(_month.year, _month.month - 1, 1));
    _loadMonth();
  }

  void _nextMonth() {
    setState(() => _month = DateTime(_month.year, _month.month + 1, 1));
    _loadMonth();
  }

  void _goToday() {
    setState(() {
      _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
      _selectedDate = _dOnly(DateTime.now());
    });
    _loadMonth();
  }

  Future<void> _pickMonth() async {
    DateTime temp = _month;

    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      builder: (ctx) {
        return Container(
          height: 260,
          color: Colors.white,
          child: Column(
            children: [
              SizedBox(
                height: 210,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: _month,
                  maximumDate: DateTime(2100),
                  minimumDate: DateTime(2000),
                  onDateTimeChanged: (d) => temp = DateTime(d.year, d.month, 1),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(temp),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked != null) {
      setState(() {
        _month = DateTime(picked.year, picked.month, 1);
        _selectedDate = DateTime(picked.year, picked.month, 1);
      });
      _loadMonth();
    }
  }

  Future<void> _openNewOrder() async {
    final result = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderPage(initialDate: _selectedDate),
      ),
    );

    if (result != null) {
      setState(() => _selectedDate = _dOnly(result));
      setState(
        () => _month = DateTime(_selectedDate.year, _selectedDate.month, 1),
      );
      _loadMonth();
    }
  }

  _DayStats get _stats {
    final list = _selectedOrders;
    double sales = 0, profit = 0, unpaid = 0;
    int paid = 0, unpaidCount = 0;

    for (final o in list) {
      final s = _asDouble(o['Sales'] ?? o['sales']);
      final p = _asDouble(o['Profit'] ?? o['profit']);
      final isPaid = _isPaid(o);

      sales += s;
      profit += p;
      if (isPaid) {
        paid++;
      } else {
        unpaidCount++;
        unpaid += s;
      }
    }

    return _DayStats(
      count: list.length,
      sales: sales,
      profit: profit,
      unpaid: unpaid,
      paidCount: paid,
      unpaidCount: unpaidCount,
    );
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF315A67);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sipariş Takvimi'),
        backgroundColor: primary,
        actions: [
          IconButton(
            tooltip: 'Bugün',
            onPressed: _goToday,
            icon: const Icon(Icons.today_rounded),
          ),
          IconButton(
            tooltip: 'Yenile',
            onPressed: _loading ? null : _loadMonth,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        onPressed: _openNewOrder,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Sipariş'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4F5), Color(0xFFD5E1E3)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 10)),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    sliver: SliverToBoxAdapter(
                      child: _MonthHeader(
                        title: _monthTitle(_month),
                        onPrev: _prevMonth,
                        onNext: _nextMonth,
                        onPick: _pickMonth,
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 10)),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: _CalendarGrid(
                            month: _month,
                            selected: _selectedDate,
                            byDay: _byDay,
                            onTapDay: (d) =>
                                setState(() => _selectedDate = _dOnly(d)),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 10)),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    sliver: SliverToBoxAdapter(
                      child: _SelectedDaySummary(
                        primary: primary,
                        dayText: _dayLabel(_selectedDate),
                        stats: _stats,
                        money: _formatMoney,
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 8)),

                  _buildOrdersSliver(primary),

                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ✅ DÜZELTİLDİ: return type = Widget
  Widget _buildOrdersSliver(Color primary) {
    if (_loading) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 30),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'Hata: $_error',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      );
    }

    final list = _selectedOrders;

    if (list.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 18),
          child: Center(
            child: Text(
              'Bu gün için sipariş yok.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
      sliver: SliverList.separated(
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final o = list[index];
          final id = (o['OrderID'] ?? o['orderID'] ?? '').toString();
          final product = (o['ProductName'] ?? o['productName'] ?? '')
              .toString();
          final sales = _asDouble(o['Sales'] ?? o['sales']);
          final profit = _asDouble(o['Profit'] ?? o['profit']);
          final paid = _isPaid(o);

          final statusText = paid ? 'Ödendi' : 'Ödenmedi';
          final statusColor = paid ? Colors.green : const Color(0xFF7E1B1B);

          return Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      paid
                          ? Icons.verified_rounded
                          : Icons.error_outline_rounded,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Sipariş #$id',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StatusPill(text: statusText, color: statusColor),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          product,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _MiniChip(
                              icon: Icons.payments_outlined,
                              label: 'Satış: ${_formatMoney(sales)}',
                              tint: primary,
                            ),
                            _MiniChip(
                              icon: Icons.trending_up_rounded,
                              label: 'Kâr: ${_formatMoney(profit)}',
                              tint: Colors.deepOrange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/* ===================== UI WIDGETS ===================== */

class _MonthHeader extends StatelessWidget {
  final String title;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPick;

  const _MonthHeader({
    required this.title,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPick,
              child: Column(
                children: const [
                  // başlık üstten geliyor, burada sadece açıklama
                  SizedBox(height: 0),
                ],
              ),
            ),
          ),
          // title + hint ortada olsun diye:
          Expanded(
            flex: 6,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPick,
              child: Column(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Ay seçmek için dokun',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final Map<DateTime, List<Map<String, dynamic>>> byDay;
  final ValueChanged<DateTime> onTapDay;

  const _CalendarGrid({
    required this.month,
    required this.selected,
    required this.byDay,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final firstWeekday = (first.weekday + 6) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final cells = List<DateTime?>.filled(42, null);
    for (int day = 1; day <= daysInMonth; day++) {
      final idx = firstWeekday + (day - 1);
      cells[idx] = DateTime(month.year, month.month, day);
    }

    const weekLabels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: weekLabels
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cells.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.6,
            ),
            itemBuilder: (context, index) {
              final d = cells[index];
              if (d == null) return const SizedBox.shrink();

              final dayOnly = DateUtils.dateOnly(d);
              final isSelected = DateUtils.isSameDay(dayOnly, selected);
              final count = byDay[dayOnly]?.length ?? 0;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onTapDay(dayOnly),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF315A67) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          '${d.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      if (count > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF315A67),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: isSelected
                                    ? const Color(0xFF315A67)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SelectedDaySummary extends StatelessWidget {
  final Color primary;
  final String dayText;
  final _DayStats stats;
  final String Function(double) money;

  const _SelectedDaySummary({
    required this.primary,
    required this.dayText,
    required this.stats,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dayText,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SumCard(
                  title: 'Sipariş',
                  value: '${stats.count}',
                  icon: Icons.receipt_long_rounded,
                  tint: primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SumCard(
                  title: 'Satış',
                  value: money(stats.sales),
                  icon: Icons.payments_rounded,
                  tint: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SumCard(
                  title: 'Kâr',
                  value: money(stats.profit),
                  icon: Icons.trending_up_rounded,
                  tint: Colors.deepOrange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SumCard(
                  title: 'Ödenmeyen',
                  value: money(stats.unpaid),
                  icon: Icons.warning_amber_rounded,
                  tint: const Color(0xFF7E1B1B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              _StatusPill(
                text: 'Ödendi: ${stats.paidCount}',
                color: Colors.green,
              ),
              _StatusPill(
                text: 'Ödenmedi: ${stats.unpaidCount}',
                color: const Color(0xFF7E1B1B),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SumCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color tint;

  const _SumCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tint.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const _StatusPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;

  const _MiniChip({
    required this.icon,
    required this.label,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tint.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tint),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: tint,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayStats {
  final int count;
  final double sales;
  final double profit;
  final double unpaid;
  final int paidCount;
  final int unpaidCount;

  const _DayStats({
    required this.count,
    required this.sales,
    required this.profit,
    required this.unpaid,
    required this.paidCount,
    required this.unpaidCount,
  });
}
