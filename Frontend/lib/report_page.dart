  import 'package:flutter/material.dart';
  import 'package:intl/intl.dart';
  import 'package:fl_chart/fl_chart.dart';
  import 'api.dart';
  import 'dart:math';

  import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
  class ReportsPage extends StatefulWidget {
    const ReportsPage({super.key});

    @override
    State<ReportsPage> createState() => _ReportsPageState();
  }

class _ReportsPageState extends State<ReportsPage> {

  final GlobalKey _reportPdfKey = GlobalKey();
  bool _isPdfGenerating = false;

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _kpis;
  Map<String, dynamic>? _performance;
  List<Map<String, dynamic>> _topProducts = [];

  int? selectedWarehouseId;
  List<Map<String, dynamic>> warehouses = [];

  DateTime? selectedStartDate;
  DateTime? selectedEndDate;

  String? selectedCategory;
  String? selectedPaymentMethod;

  int? selectedCustomerId;
  int? selectedSupplierId;

  List<Map<String, dynamic>> paymentMethods = [];
  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> suppliers = [];
  List<Map<String, dynamic>> warehouseData = [];
  List<Map<String, dynamic>> categoryData = [];

  List<Map<String, dynamic>> salesTrendData = [];
  String salesTrendPeriod = 'monthly';
  int deadStockDays = 90;
  List<Map<String, dynamic>> deadStockData = [];

  final List<Color> _warehouseBarColors = const [
    Color(0xFF315A67),
    Color(0xFF4F7C82),
    Color(0xFF6A8B96),
    Color(0xFF8AA7A8),
    Color(0xFF5B6C8F),
    Color(0xFF7A5F9A),
    Color(0xFFB26E63),
    Color(0xFF4E8D73),
  ];

  final List<Color> _categoryBarColors = const [
    Color(0xFF6C63FF),
    Color(0xFF26A69A),
    Color(0xFFFF8A65),
    Color(0xFF42A5F5),
    Color(0xFFAB47BC),
    Color(0xFF66BB6A),
    Color(0xFFFFCA28),
    Color(0xFF8D6E63),
  ];

  List<Map<String, dynamic>> categories = [];

  Widget _sheetDropdown<T>({
    required String label,
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              hint: Text(hint),
              isExpanded: true,
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildFilterSummaryRow() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _filterChip(
          icon: Icons.calendar_today_outlined,
          text: _dateChipText(),
          onTap: _openDateFilterSheet,
        ),
        _filterChip(
          icon: Icons.credit_card_outlined,
          text: _paymentMethodChipText(),
          onTap: _openPaymentMethodSheet,
        ),
        _filterChip(
          icon: Icons.person_outline,
          text: _customerChipText(),
          onTap: _openCustomerSheet,
        ),
        _filterChip(
          icon: Icons.local_shipping_outlined,
          text: _supplierChipText(),
          onTap: _openSupplierSheet,
        ),
        _filterChip(
          icon: Icons.category_outlined,
          text: _categoryChipText(),
          onTap: _openCategorySheet,
        ),
        _filterChip(
          icon: Icons.warehouse_outlined,
          text: _warehouseChipText(),
          onTap: _openWarehouseSheet,
        ),
      ],
    );
  }
  Widget _filterChip({
    required IconData icon,
    required String text,
    VoidCallback? onTap,
    bool outlined = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: outlined ? const Color(0xFF315A67).withOpacity(0.45) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: const Color(0xFF315A67)),
            const SizedBox(width: 8),
            Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),
      ),
    );
  }


  @override
  void initState() {
    super.initState();
    loadFilterOptions();
    loadReportData();
  }


  String _dateChipText() {
    if (selectedStartDate == null || selectedEndDate == null) {
      return 'Tarih: Tümü';
    }

    final start = selectedStartDate!;
    final end = selectedEndDate!;

    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return 'Tarih: ${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')}.${start.year}';
    }

    return 'Tarih: ${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')}.${start.year}'
        ' - '
        '${end.day.toString().padLeft(2, '0')}.${end.month.toString().padLeft(2, '0')}.${end.year}';
  }

  String _warehouseChipText() {
    if (selectedWarehouseId == null) return 'Depo: Tümü';

    final match = warehouses.cast<Map<String, dynamic>?>().firstWhere(
      (e) => e?['id'] == selectedWarehouseId,
      orElse: () => null,
    );

    return 'Depo: ${match?['name'] ?? 'Tümü'}';
  }

  String _paymentMethodChipText() {
    return 'Yöntem: ${selectedPaymentMethod ?? 'Tümü'}';
  }


  String _customerChipText() {
    if (selectedCustomerId == null) return 'Müşteri: Tümü';

    final match = customers.cast<Map<String, dynamic>?>().firstWhere(
      (e) => e?['id'] == selectedCustomerId,
      orElse: () => null,
    );

    return 'Müşteri: ${match?['name'] ?? 'Tümü'}';
  }

  String _supplierChipText() {
    if (selectedSupplierId == null) return 'Tedarikçi: Tümü';

    final match = suppliers.cast<Map<String, dynamic>?>().firstWhere(
      (e) => e?['id'] == selectedSupplierId,
      orElse: () => null,
    );

    return 'Tedarikçi: ${match?['name'] ?? 'Tümü'}';
  }

  String _categoryChipText() {
    if (selectedCategory == null || selectedCategory!.isEmpty) {
      return 'Kategori: Tümü';
    }
    return 'Kategori: $selectedCategory';
  }


    String formatNumber(dynamic value) {
      final number = value is num
          ? value
          : num.tryParse(value?.toString() ?? '0') ?? 0;

      return NumberFormat.decimalPattern('tr_TR').format(number);
    }

    String formatCurrency(dynamic value) {
      final number = value is num
          ? value
          : num.tryParse(value?.toString() ?? '0') ?? 0;

      return NumberFormat.currency(
        locale: 'tr_TR',
        symbol: '₺',
        decimalDigits: 0,
      ).format(number);
    }
    String formatDecimal(dynamic value) {
      final number = value is num
          ? value
          : num.tryParse(value?.toString() ?? '0') ?? 0;

      return number.toStringAsFixed(2);
    }
    String formatWholeNumber(dynamic value) {
    final number = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '0') ?? 0;

    return NumberFormat.decimalPattern('tr_TR').format(number.round());
  }

  String compactWholeNumber(num value) {
    final rounded = value.round();

    if (rounded >= 1000000) {
      return '${(rounded / 1000000).toStringAsFixed(0)}M';
    }
    if (rounded >= 1000) {
      return '${(rounded / 1000).toStringAsFixed(0)}K';
    }
    return rounded.toString();
  }

    String _shortCategoryLabel(String name) {
    final text = name.trim();
    if (text.isEmpty) return '';

    final parts = text.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();

    if (parts.length == 1) {
      return parts.first.length <= 5
          ? parts.first
          : '${parts.first.substring(0, 5)}.';
    }

    final initials = parts.take(3).map((e) => e[0].toUpperCase()).join();
    return initials;
  }

  String _compactMoney(num value) {
    if (value >= 1000000) {
      return '₺${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '₺${(value / 1000).toStringAsFixed(1)}K';
    }
    return '₺${value.toStringAsFixed(0)}';
  }

  double _niceChartStep(double maxValue) {
    if (maxValue <= 0) return 1;

    final roughStep = maxValue / 5;
    final magnitude = pow(10, (log(roughStep) / ln10).floor()).toDouble();
    final normalized = roughStep / magnitude;

    double niceNormalized;
    if (normalized <= 1) {
      niceNormalized = 1;
    } else if (normalized <= 2) {
      niceNormalized = 2;
    } else if (normalized <= 5) {
      niceNormalized = 5;
    } else {
      niceNormalized = 10;
    }

    final step = niceNormalized * magnitude;
    return step < 1 ? 1 : step.roundToDouble();
  }

  double _niceChartMax(double maxValue) {
    final step = _niceChartStep(maxValue);
    return ((maxValue / step).ceil() * step).roundToDouble();
  }

  String _extractYearFromTrendLabel(String label) {
    final text = label.trim();

    // monthly format: 2018-10
    final monthlyMatch = RegExp(r'^(\d{4})-\d{2}$').firstMatch(text);
    if (monthlyMatch != null) {
      return monthlyMatch.group(1)!;
    }

    // daily format: 02.06.2018
    final dailyMatch = RegExp(r'(\d{4})$').firstMatch(text);
    if (dailyMatch != null) {
      return dailyMatch.group(1)!;
    }

    return text;
  }

Future<void> _downloadReportPdf() async {
  if (_isPdfGenerating) return;

  setState(() {
    _isPdfGenerating = true;
  });

  try {
    await Future.delayed(const Duration(milliseconds: 100));

    final boundary =
        _reportPdfKey.currentContext!.findRenderObject()
            as RenderRepaintBoundary;

    final ui.Image image =
        await boundary.toImage(pixelRatio: 2.0);

    final ByteData? byteData =
        await image.toByteData(
          format: ui.ImageByteFormat.png,
        );

    if (byteData == null) return;

    final Uint8List imageBytes =
        byteData.buffer.asUint8List();

    final pdf = pw.Document();

    final imageProvider = pw.MemoryImage(imageBytes);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(12),
        build: (context) {
          return pw.Center(
            child: pw.Image(
              imageProvider,
              fit: pw.BoxFit.contain,
            ),
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'raporlar.pdf',
    );
  } catch (e) {
    debugPrint('PDF hata: $e');
  } finally {
    if (mounted) {
      setState(() {
        _isPdfGenerating = false;
      });
    }
  }
}


  Future<void> loadFilterOptions() async {
    try {
    final results = await Future.wait([
      Api.fetchPaymentMethods(),
      Api.fetchReportCustomers(),
      Api.fetchReportSuppliers(),
      Api.fetchReportWarehouses(),
      Api.fetchReportCategories(),
    ]);

      setState(() {
        paymentMethods = List<Map<String, dynamic>>.from(results[0]);
        customers = List<Map<String, dynamic>>.from(results[1]);
        suppliers = List<Map<String, dynamic>>.from(results[2]);
        warehouses = List<Map<String, dynamic>>.from(results[3]);
        categories = List<Map<String, dynamic>>.from(results[4]);
      });
    } catch (e) {
      debugPrint('Filtre seçenekleri yüklenemedi: $e');
    }
  }

  Future<void> loadReportData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        Api.fetchReportKpis(
          startDate: selectedStartDate,
          endDate: selectedEndDate,
          category: selectedCategory,
          paymentMethod: selectedPaymentMethod,
          customerId: selectedCustomerId,
          supplierId: selectedSupplierId,
          warehouseId: selectedWarehouseId,
        ),
        Api.fetchReportPerformance(
          startDate: selectedStartDate,
          endDate: selectedEndDate,
          category: selectedCategory,
          paymentMethod: selectedPaymentMethod,
          customerId: selectedCustomerId,
          supplierId: selectedSupplierId,
          warehouseId: selectedWarehouseId,
        ),
        Api.fetchTopProducts(
          startDate: selectedStartDate,
          endDate: selectedEndDate,
          category: selectedCategory,
          paymentMethod: selectedPaymentMethod,
          customerId: selectedCustomerId,
          supplierId: selectedSupplierId,
          warehouseId: selectedWarehouseId,
        ),
        Api.fetchWarehouseStock({
          'startDate': selectedStartDate?.toIso8601String(),
          'endDate': selectedEndDate?.toIso8601String(),
          'category': selectedCategory,
          'paymentMethod': selectedPaymentMethod,
          'customerId': selectedCustomerId,
          'supplierId': selectedSupplierId,
          'warehouseId': selectedWarehouseId,
        }),
        Api.fetchCategoryPerformance({
          'startDate': selectedStartDate?.toIso8601String(),
          'endDate': selectedEndDate?.toIso8601String(),
          'category': selectedCategory,
          'paymentMethod': selectedPaymentMethod,
          'customerId': selectedCustomerId,
          'supplierId': selectedSupplierId,
          'warehouseId': selectedWarehouseId,
        }),
        Api.fetchSalesTrend(
        startDate: selectedStartDate,
        endDate: selectedEndDate,
        category: selectedCategory,
        paymentMethod: selectedPaymentMethod,
        customerId: selectedCustomerId,
        supplierId: selectedSupplierId,
        warehouseId: selectedWarehouseId,
        period: salesTrendPeriod,
      ),
      Api.fetchDeadStockByCategory(
        startDate: selectedStartDate,
        endDate: selectedEndDate,
        category: selectedCategory,
        paymentMethod: selectedPaymentMethod,
        customerId: selectedCustomerId,
        supplierId: selectedSupplierId,
        warehouseId: selectedWarehouseId,
        deadStockDays: deadStockDays,
      ),
      ]);

      if (!mounted) return;

      setState(() {
        _kpis = results[0] as Map<String, dynamic>;
        _performance = results[1] as Map<String, dynamic>;
        _topProducts = results[2] as List<Map<String, dynamic>>;
        warehouseData = List<Map<String, dynamic>>.from(results[3] as List);
        categoryData = List<Map<String, dynamic>>.from(results[4] as List);
        salesTrendData = List<Map<String, dynamic>>.from(results[5] as List);
        deadStockData = List<Map<String, dynamic>>.from(results[6] as List);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }
    Future<void> _pickSingleDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedStartDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('tr', 'TR'),
    );

    if (picked != null) {
      setState(() {
        selectedStartDate = picked;
        selectedEndDate = picked;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('tr', 'TR'),
      initialDateRange:
          selectedStartDate != null && selectedEndDate != null
              ? DateTimeRange(start: selectedStartDate!, end: selectedEndDate!)
              : null,
    );

    if (picked != null) {
      setState(() {
        selectedStartDate = picked.start;
        selectedEndDate = picked.end;
      });
    }
  }


    Future<void> _openDateFilterSheet() async {
    DateTime? tempStartDate = selectedStartDate;
    DateTime? tempEndDate = selectedEndDate;

    String dateLabel() {
      if (tempStartDate == null || tempEndDate == null) {
        return 'Tarih aralığı seç';
      }

      if (tempStartDate!.year == tempEndDate!.year &&
          tempStartDate!.month == tempEndDate!.month &&
          tempStartDate!.day == tempEndDate!.day) {
        return '${tempStartDate!.day.toString().padLeft(2, '0')}.${tempStartDate!.month.toString().padLeft(2, '0')}.${tempStartDate!.year}';
      }

      return '${tempStartDate!.day.toString().padLeft(2, '0')}.${tempStartDate!.month.toString().padLeft(2, '0')}.${tempStartDate!.year}'
          ' - '
          '${tempEndDate!.day.toString().padLeft(2, '0')}.${tempEndDate!.month.toString().padLeft(2, '0')}.${tempEndDate!.year}';
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F7F8),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Tarih Filtresi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 28),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          locale: const Locale('tr', 'TR'),
                          initialDateRange:
                              tempStartDate != null && tempEndDate != null
                                  ? DateTimeRange(start: tempStartDate!, end: tempEndDate!)
                                  : null,
                        );

                        if (picked != null) {
                          setModalState(() {
                            tempStartDate = picked.start;
                            tempEndDate = picked.end;
                          });
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.78),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, color: Color(0xFF315A67)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                dateLabel(),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setModalState(() {
                                tempStartDate = null;
                                tempEndDate = null;
                              });
                            },
                            icon: const Icon(Icons.cleaning_services_outlined),
                            label: const Text('Temizle'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                selectedStartDate = tempStartDate;
                                selectedEndDate = tempEndDate;
                              });
                              Navigator.pop(context);
                              loadReportData();
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('Uygula'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF315A67),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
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
      },
    );
  }
  Future<void> _openSingleSelectSheet<T>({
    required String title,
    required T? currentValue,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onApply,
  }) async {
    T? tempValue = currentValue;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F7F8),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 28),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _sheetDropdown<T>(
                      label: title,
                      value: tempValue,
                      hint: 'Tümü',
                      items: items,
                      onChanged: (v) => setModalState(() => tempValue = v),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setModalState(() {
                                tempValue = null;
                              });
                            },
                            icon: const Icon(Icons.cleaning_services_outlined),
                            label: const Text('Temizle'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              onApply(tempValue);
                              Navigator.pop(context);
                              loadReportData();
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('Uygula'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF315A67),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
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
      },
    );
  }

  Future<void> _openPaymentMethodSheet() async {
    await _openSingleSelectSheet<String>(
      title: 'Ödeme Yöntemi',
      currentValue: selectedPaymentMethod,
      items: paymentMethods.map((item) {
        return DropdownMenuItem<String>(
          value: item['value']?.toString(),
          child: Text(item['label']?.toString() ?? ''),
        );
      }).toList(),
      onApply: (value) {
        setState(() {
          selectedPaymentMethod = value;
        });
      },
    );
  }
  Future<void> _openCustomerSheet() async {
    await _openSingleSelectSheet<int>(
      title: 'Müşteri',
      currentValue: selectedCustomerId,
      items: customers.map((item) {
        return DropdownMenuItem<int>(
          value: item['id'] as int,
          child: Text(item['name']?.toString() ?? ''),
        );
      }).toList(),
      onApply: (value) {
        setState(() {
          selectedCustomerId = value;
        });
      },
    );
  }
  Future<void> _openSupplierSheet() async {
    await _openSingleSelectSheet<int>(
      title: 'Tedarikçi',
      currentValue: selectedSupplierId,
      items: suppliers.map((item) {
        return DropdownMenuItem<int>(
          value: item['id'] as int,
          child: Text(item['name']?.toString() ?? ''),
        );
      }).toList(),
      onApply: (value) {
        setState(() {
          selectedSupplierId = value;
        });
      },
    );
  }
  Future<void> _openWarehouseSheet() async {
    await _openSingleSelectSheet<int>(
      title: 'Depo',
      currentValue: selectedWarehouseId,
      items: warehouses.map((item) {
        return DropdownMenuItem<int>(
          value: item['id'] as int,
          child: Text(item['name']?.toString() ?? ''),
        );
      }).toList(),
      onApply: (value) {
        setState(() {
          selectedWarehouseId = value;
        });
      },
    );
  }

  Future<void> _openCategorySheet() async {
    await _openSingleSelectSheet<String>(
      title: 'Kategori',
      currentValue: selectedCategory,
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('Tümü'),
        ),
        ...categories.map((item) {
          final name = (item['name'] ?? '').toString();
          return DropdownMenuItem<String>(
            value: name,
            child: Text(name),
          );
        }),
      ],
      onApply: (value) {
        setState(() {
          selectedCategory = value;
        });
      },
    );
  }




  void _clearFilters() {
    setState(() {
      selectedStartDate = null;
      selectedEndDate = null;
      selectedCategory = null;
      selectedPaymentMethod = null;
      selectedCustomerId = null;
      selectedSupplierId = null;
      selectedWarehouseId = null;
    });

    loadReportData();
  }

  void _applyFilters() {
    loadReportData();
  }

    String _formatDateRangeLabel() {
    if (selectedStartDate == null || selectedEndDate == null) {
      return 'Tarih Seç';
    }

    final start = selectedStartDate!;
    final end = selectedEndDate!;

    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return '${start.day.toString().padLeft(2, '0')}.'
          '${start.month.toString().padLeft(2, '0')}.'
          '${start.year}';
    }

    return '${start.day.toString().padLeft(2, '0')}.'
        '${start.month.toString().padLeft(2, '0')}.'
        '${start.year}'
        ' - '
        '${end.day.toString().padLeft(2, '0')}.'
        '${end.month.toString().padLeft(2, '0')}.'
        '${end.year}';
  }

    

    

    

    

    Widget _kpiCard({
    required String title,
    required String value,
  }) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _performanceCard({
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      width: 250,
      height: 110,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildPerformancePanel() {
    final turnoverRaw = _performance!['inventoryTurnoverRatio'] ?? 0;
    final daysRaw = _performance!['daysOfInventory'] ?? 0;

    final double turnover = turnoverRaw is num
        ? turnoverRaw.toDouble()
        : double.tryParse(turnoverRaw.toString()) ?? 0;

    final int days = daysRaw is num
        ? daysRaw.round()
        : int.tryParse(daysRaw.toString()) ?? 0;

    // Stok devir hızı için görsel sınır
    const double turnoverMax = 6.0;
    final double turnoverClamped = turnover.clamp(0, turnoverMax);

    String turnoverStatus;
    Color turnoverColor;

    if (turnover < 1.5) {
      turnoverStatus = 'Düşük';
      turnoverColor = Colors.red;
    } else if (turnover < 3.0) {
      turnoverStatus = 'Orta';
      turnoverColor = Colors.amber;
    } else {
      turnoverStatus = 'İyi';
      turnoverColor = Colors.green;
    }

    String daysStatus;
    Color daysColor;

    if (days >= 200) {
      daysStatus = 'Yüksek';
      daysColor = Colors.red;
    } else if (days >= 100) {
      daysStatus = 'Orta';
      daysColor = Colors.amber;
    } else {
      daysStatus = 'İyi';
      daysColor = Colors.green;
    }

    final String daysDisplay = days >= 365 ? '365+' : '$days';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Stok Performans Özeti',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1F2937),
        ),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: Column(
          children: [
            Expanded(
              child: _buildGaugeMetricCard(
                title: 'Stok Devir Hızı',
                valueText: '${turnover.toStringAsFixed(1)}x',
                statusText: turnoverStatus,
                statusColor: turnoverColor,
                subtitle: 'Yıllık stok dönüşü',
                value: turnoverClamped,
                maxValue: turnoverMax,
                progressColor: turnoverColor,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _buildGaugeMetricCard(
                title: 'Stokta Kalma Süresi',
                valueText: '$daysDisplay gün',
                statusText: daysStatus,
                statusColor: daysColor,
                subtitle: 'Ort. bekleme süresi',
                value: days.toDouble().clamp(0, 365),
                maxValue: 365,
                progressColor: daysColor,
              ),
            ),
          ],
        ),
      ),
    ],
  ),
    );
  }

  Widget _buildGaugeMetricCard({
    required String title,
    required String valueText,
    required String statusText,
    required Color statusColor,
    required String subtitle,
    required double value,
    required double maxValue,
    required Color progressColor,
  }) {
    return Container(
      
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 98,
            child: _SemiGauge(
              value: value,
              maxValue: maxValue,
              progressColor: progressColor,
              centerText: valueText,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildStockDistributionPanel() {
    final totalProducts = (_kpis!['totalProducts'] ?? 0).toDouble();
    final criticalProducts = (_kpis!['criticalProducts'] ?? 0).toDouble();
    final outOfStockProducts = (_kpis!['outOfStockProducts'] ?? 0).toDouble();

    final healthyProducts =
        (totalProducts - criticalProducts - outOfStockProducts).clamp(0, double.infinity);

    final bool isAllZero =
        totalProducts == 0 &&
        healthyProducts == 0 &&
        criticalProducts == 0 &&
        outOfStockProducts == 0;


  final double visibleHealthy =
      healthyProducts > 0 ? healthyProducts : 0;

  final double visibleCritical =
      criticalProducts > 0
          ? (criticalProducts < 8 ? 8 : criticalProducts)
          : 0;

  final double visibleOutOfStock =
      outOfStockProducts > 0
          ? (outOfStockProducts < 8 ? 8 : outOfStockProducts)
          : 0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Text(
        'Stok Durumu Dağılımı',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1F2937),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 145,
              height: 145,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      centerSpaceRadius: 52,
                      sectionsSpace: 2,
                      sections: isAllZero
                          ? [
                              PieChartSectionData(
                                value: 1,
                                color: const Color(0xFFBDBDBD),
                                radius: 22,
                                title: '',
                              ),
                            ]
                          : [
                              PieChartSectionData(
                                value: visibleHealthy,
                                color: const Color(0xFF2E7D32),
                                radius: 22,
                                title: '',
                              ),
                              PieChartSectionData(
                                value: visibleCritical,
                                color: const Color(0xFFF9A825),
                                radius: 22,
                                title: '',
                              ),
                              PieChartSectionData(
                                value: visibleOutOfStock,
                                color: const Color(0xFFC62828),
                                radius: 22,
                                title: '',
                              ),
                            ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Toplam',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatWholeNumber(totalProducts),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                _distributionLegendMini(
                  color: const Color(0xFF2E7D32),
                  title: 'Normal',
                  value: healthyProducts.toInt().toString(),
                ),
                _distributionLegendMini(
                  color: const Color(0xFFF9A825),
                  title: 'Kritik',
                  value: criticalProducts.toInt().toString(),
                ),
                _distributionLegendMini(
                  color: const Color(0xFFC62828),
                  title: 'Tükenen',
                  value: outOfStockProducts.toInt().toString(),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  ),      ),
      ),
    );
  }
  Widget _distributionLegendCompactRow({
    required Color color,
    required String title,
    required String value,
    required String percent,
  }) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          percent,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _distributionLegendMini({
    required Color color,
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$title: $value',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }

  Widget _distributionLegendRow({
    required Color color,
    required String title,
    required String value,
    required String percent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            percent,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _performanceRow({
    required String title,
    required String value,
    required String status,
    required Color color,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildTopProductsPanel() {
    if (_topProducts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'En değerli ürün verisi bulunamadı.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      );
    }

    double maxValue = 0;
    for (final item in _topProducts) {
      final raw = item['stockValue'] ?? 0;
      final value =
          raw is num ? raw.toDouble() : double.tryParse(raw.toString()) ?? 0;
      if (value > maxValue) {
        maxValue = value;
      }
    }

    if (maxValue <= 0) maxValue = 1;

  return Container(
  width: double.infinity,
  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
  decoration: BoxDecoration(
    color: Colors.white.withOpacity(0.95),
    borderRadius: BorderRadius.circular(20),
    boxShadow: const [
      BoxShadow(
        color: Colors.black12,
        blurRadius: 14,
        offset: Offset(0, 6),
      ),
    ],
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'En Değerli Ürünler',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1F2937),
        ),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _topProducts.take(4).map((item) {
            final productName = (item['productName'] ?? '').toString();
            final rawValue = item['stockValue'] ?? 0;
            final double stockValue = rawValue is num
                ? rawValue.toDouble()
                : double.tryParse(rawValue.toString()) ?? 0;

            return _topProductBarRow(
              productName: productName,
              stockValue: stockValue,
              maxValue: maxValue,
            );
          }).toList(),
        ),
      ),
    ],
  ),
);
  }
  Widget _topProductBarRow({
    required String productName,
    required double stockValue,
    required double maxValue,
  }) {
    final ratio = (stockValue / maxValue).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                productName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              formatCurrency(stockValue),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: const Color(0xFFE5E7EB),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF315A67),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Text(
          'Hata: $_error',
          style: const TextStyle(color: Colors.red),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_kpis == null) {
      return const Center(
        child: Text(
          'Rapor verisi bulunamadı.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1650),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: _buildFilterSummaryRow(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: _clearFilters,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          foregroundColor: const Color(0xFF315A67),
                        ),
                        icon: const Icon(
                          Icons.cleaning_services,
                          color: Color(0xFF315A67),
                        ),
                        label: const Text(
                          'Temizle',
                          style: TextStyle(color: Color(0xFF315A67)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _kpiCard(
                          title: 'Toplam Ürün',
                          value: formatNumber(_kpis!['totalProducts']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          title: 'Toplam Stok',
                          value: formatNumber(_kpis!['totalStockQty']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          title: 'Kritik Ürün',
                          value: formatNumber(_kpis!['criticalProducts']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          title: 'Stok Değeri',
                          value: formatCurrency(_kpis!['totalStockValue']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          title: 'Stokta Bitmiş',
                          value: formatNumber(_kpis!['outOfStockProducts']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          title: 'Potansiyel Satış',
                          value: formatCurrency(_kpis!['potentialSalesValue']),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 240,
                          child: _buildPerformancePanel(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _buildTopProductsPanel(),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 2,
                                      child: _buildWarehouseChart(warehouseData),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 2,
                                      child: _buildCategoryChart(categoryData),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: _buildSalesTrendChart(salesTrendData),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: _buildStockDistributionPanel(),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 3,
                                    child: _buildDeadStockChart(deadStockData),
                                  ),
                                ],
                              ),
                            ),
                            ],
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RAPORLAR'),
        backgroundColor: const Color(0xFF315A67),
actions: [
IconButton(
  tooltip: 'PDF indir',
  onPressed: _isPdfGenerating ? null : _downloadReportPdf,
  icon: _isPdfGenerating
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
      : const Icon(Icons.picture_as_pdf_outlined),
),
  IconButton(
    tooltip: 'Yenile',
    onPressed: () async {
      await loadFilterOptions();
      await loadReportData();
    },
    icon: const Icon(Icons.refresh),
  ),
],
      ),
body: RepaintBoundary(
  key: _reportPdfKey,
  child: Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFEFF4F5), Color(0xFFD5E1E3)],
      ),
    ),
    child: _buildBody(),
  ),
),
    );
  }

    Widget _buildWarehouseChart(List<Map<String, dynamic>> data) {
    if (data.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'Depo bazlı stok verisi bulunamadı.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      );
    }

    double rawMaxY = 0;
    for (final row in data) {
      final raw = row['totalStock'] ?? 0;
      final val = raw is num ? raw.toDouble() : double.tryParse(raw.toString()) ?? 0;
      if (val > rawMaxY) rawMaxY = val;
    }
    if (rawMaxY <= 0) rawMaxY = 1;

    final interval = _niceChartStep(rawMaxY);
    final chartMaxY = _niceChartMax(rawMaxY);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Depoya Göre Stok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: BarChart(
            BarChartData(
              maxY: chartMaxY,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                horizontalInterval: interval,
              ),
                borderData: FlBorderData(
                show: true,
                border: Border.all(
                  color: const Color(0xFF424242),
                  width: 1.2,
                ),
              ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        if (value < 0 || value > chartMaxY) {
                          return const SizedBox();
                        }

                        return Text(
                          formatWholeNumber(value),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= data.length) {
                          return const SizedBox();
                        }

                          final name = (data[i]['warehouseName'] ?? '').toString();
                          final shortName = name
                              .replaceAll(' Depo', '')
                              .replaceAll('Deposu', '')
                              .trim();

                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              shortName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  tooltipRoundedRadius: 10,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final row = data[group.x.toInt()];
                    final name = (row['warehouseName'] ?? '').toString();
                    final value = rod.toY.round();

                    return BarTooltipItem(
                      '$name\n${formatWholeNumber(value)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
                barGroups: data.asMap().entries.map((entry) {
                  final i = entry.key;
                  final row = entry.value;
                  final raw = row['totalStock'] ?? 0;
                  final y = raw is num
                      ? raw.toDouble()
                      : double.tryParse(raw.toString()) ?? 0;
                  final color = _warehouseBarColors[i % _warehouseBarColors.length];

                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: y,
                        width: 18,
                        borderRadius: BorderRadius.circular(6),
                        color: color,
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );

  }

  Widget _buildCategoryChart(List<Map<String, dynamic>> data) {
    if (data.isEmpty) {
      return Container(
        width: 470,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'Kategori performans verisi bulunamadı.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      );
    }

      final topData = data.take(7).toList();

      double rawMaxY = 0;
      for (final row in topData) {
        final raw = row['totalStockValue'] ?? 0;
        final val = raw is num ? raw.toDouble() : double.tryParse(raw.toString()) ?? 0;
        if (val > rawMaxY) rawMaxY = val;
      }
      if (rawMaxY <= 0) rawMaxY = 1;

      final interval = _niceChartStep(rawMaxY);
      final chartMaxY = _niceChartMax(rawMaxY);

    return Container(
      width: 470,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kategori Performansı',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: BarChart(
            BarChartData(
              maxY: chartMaxY,
              minY: 0,
              alignment: BarChartAlignment.spaceEvenly,
              gridData: FlGridData(
                show: true,
                horizontalInterval: interval,
              ),
                borderData: FlBorderData(
                show: true,
                border: Border.all(
                  color: const Color(0xFF424242),
                  width: 1.2,
                ),
              ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        if (value < 0 || value > chartMaxY) {
                          return const SizedBox();
                        }

                        return Text(
                          compactWholeNumber(value),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= topData.length) {
                          return const SizedBox();
                        }

                        final name = (topData[i]['categoryName'] ?? '').toString();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _shortCategoryLabel(name),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  tooltipRoundedRadius: 10,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final row = topData[group.x.toInt()];
                    final name = (row['categoryName'] ?? '').toString();
                    final value = rod.toY.round();

                    return BarTooltipItem(
                      '$name\n₺${formatWholeNumber(value)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
                barGroups: topData.asMap().entries.map((entry) {
                  final i = entry.key;
                  final row = entry.value;
                  final raw = row['totalStockValue'] ?? 0;
                  final y = raw is num
                      ? raw.toDouble()
                      : double.tryParse(raw.toString()) ?? 0;
                  final color = _categoryBarColors[i % _categoryBarColors.length];

                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: y,
                        width: 18,
                        borderRadius: BorderRadius.circular(6),
                        color: color,
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildSalesTrendChart(List<Map<String, dynamic>> data) {
    if (data.isEmpty) {
      return Container(
        width: 960,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'Satış trend verisi bulunamadı.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      
      );
    }

    final spots = <FlSpot>[];
    double rawMaxY = 0;

    for (int i = 0; i < data.length; i++) {
      final raw = data[i]['totalSales'] ?? 0;
      final y = raw is num ? raw.toDouble() : double.tryParse(raw.toString()) ?? 0;
      if (y > rawMaxY) rawMaxY = y;
      spots.add(FlSpot(i.toDouble(), y));
    }

    if (rawMaxY <= 0) rawMaxY = 1;

    final interval = _niceChartStep(rawMaxY);
    final chartMaxY = _niceChartMax(rawMaxY);

    final List<int> yearBoundaryIndexes = [];
    String? previousYear;

    for (int i = 0; i < data.length; i++) {
      final label = (data[i]['label'] ?? '').toString();
      final year = _extractYearFromTrendLabel(label);

      if (year != previousYear) {
        yearBoundaryIndexes.add(i);
        previousYear = year;
      }
    }

    return Container(
      width: 960,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
    
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Satış Trendi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              ToggleButtons(
                isSelected: [
                  salesTrendPeriod == 'daily',
                  salesTrendPeriod == 'monthly',
                ],
                onPressed: (index) async {
                  setState(() {
                    salesTrendPeriod = index == 0 ? 'daily' : 'monthly';
                  });
                  await loadReportData();
                },
                borderRadius: BorderRadius.circular(12),
                constraints: const BoxConstraints(
                  minHeight: 34,
                  minWidth: 58,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                    child: Text(
                      'Günlük',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                    child: Text(
                      'Aylık',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LineChart( 
              LineChartData(
                minY: 0,
                maxY: chartMaxY,
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: interval,
                  drawVerticalLine: true,
                  checkToShowVerticalLine: (value) {
                    return yearBoundaryIndexes.contains(value.toInt());
                  },
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '₺${compactWholeNumber(value)}',
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= data.length) {
                          return const SizedBox();
                        }

                        if (!yearBoundaryIndexes.contains(i)) {
                          return const SizedBox();
                        }

                        final label = (data[i]['label'] ?? '').toString();
                        final year = _extractYearFromTrendLabel(label);

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            year,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final row = data[spot.x.toInt()];
                        final label = (row['label'] ?? '').toString();
                        final value = spot.y.round();

                        return LineTooltipItem(
                          '$label\n₺${formatWholeNumber(value)}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 3,
                    color: const Color(0xFF6C63FF),
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF6C63FF).withOpacity(0.15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadStockChart(List<Map<String, dynamic>> data) {
    if (data.isEmpty) {
      return Container(
        //width: 400,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'Ölü stok verisi bulunamadı.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      );
    }

    double rawMaxY = 0;
    for (final row in data) {
      final raw = row['deadStockValue'] ?? 0;
      final val = raw is num ? raw.toDouble() : double.tryParse(raw.toString()) ?? 0;
      if (val > rawMaxY) rawMaxY = val;
    }
    if (rawMaxY <= 0) rawMaxY = 1;

    final interval = _niceChartStep(rawMaxY);
    final chartMaxY = _niceChartMax(rawMaxY);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    'Ölü Stok',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ),
              ),
              ToggleButtons(
                isSelected: [
                  deadStockDays == 60,
                  deadStockDays == 90,
                  deadStockDays == 120,
                ],
                onPressed: (index) async {
                  setState(() {
                    deadStockDays = index == 0 ? 60 : index == 1 ? 90 : 120;
                  });
                  await loadReportData();
                },
                borderRadius: BorderRadius.circular(12),
                constraints: const BoxConstraints(
                  minHeight: 28,
                  minWidth: 42,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                    child: Text(
                      '60',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                    child: Text(
                      '90',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                    child: Text(
                      '120',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 0, right: 2),
              child: BarChart(
                BarChartData(
                  maxY: chartMaxY,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  groupsSpace: 8,
                  gridData: FlGridData(
                    show: true,
                    horizontalInterval: interval,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: const Color(0xFFB0BEC5),
                        strokeWidth: 1,
                        dashArray: [8, 6],
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: const Color(0xFFCFD8DC),
                        strokeWidth: 1,
                        dashArray: [8, 6],
                      );
                    },
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: const Color(0xFF424242),
                      width: 1.2,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0 || value > chartMaxY) {
                            return const SizedBox();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              compactWholeNumber(value),
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= data.length) {
                            return const SizedBox();
                          }

                          final name = (
                            data[i]['categoryName'] ??
                            data[i]['name'] ??
                            data[i]['label'] ??
                            ''
                          ).toString().trim();

                          String shortName;
                          if (name.length <= 7) {
                            shortName = name;
                          } else {
                            shortName = '${name.substring(0, 6)}.';
                          }

                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              shortName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 10,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final row = data[group.x.toInt()];
                        final name = (
                          row['categoryName'] ??
                          row['name'] ??
                          row['label'] ??
                          ''
                        ).toString();
                        final value = rod.toY.round();

                        return BarTooltipItem(
                          '$name\n₺${formatWholeNumber(value)}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: data.asMap().entries.map((entry) {
                    final i = entry.key;
                    final row = entry.value;
                    final raw = row['deadStockValue'] ?? 0;
                    final y = raw is num
                        ? raw.toDouble()
                        : double.tryParse(raw.toString()) ?? 0;

                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: y,
                          width: 16,
                          borderRadius: BorderRadius.circular(6),
                          color: const Color(0xFFD62828),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
  }

  class _SemiGauge extends StatelessWidget {
    final double value;
    final double maxValue;
    final Color progressColor;
    final String centerText;

    const _SemiGauge({
      super.key,
      required this.value,
      required this.maxValue,
      required this.progressColor,
      required this.centerText,
    });

    @override
    Widget build(BuildContext context) {
      final progress = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);

        return SizedBox(
        height: 92,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: CustomPaint(
                size: const Size(170, 92),
                painter: _SemiGaugePainter(
                  progress: progress,
                  progressColor: progressColor,
                ),
              ),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SizedBox(),
            ),
            Positioned(
              bottom: 10,
              child: Text(
                centerText,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
    class _SemiGaugePainter extends CustomPainter {
    final double progress;
    final Color progressColor;

    _SemiGaugePainter({
      required this.progress,
      required this.progressColor,
    });

    @override
    void paint(Canvas canvas, Size size) {
      const double strokeWidth = 12;
      final center = Offset(size.width / 2, size.height);
      final radius = size.width / 2 - strokeWidth;

      final rect = Rect.fromCircle(center: center, radius: radius);

      const startAngle = pi;
      const totalSweep = pi;

      final basePaint = Paint()
        ..color = const Color(0xFFE5E7EB)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;

      canvas.drawArc(rect, startAngle, totalSweep, false, basePaint);

      final valuePaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;

      final progressSweep = totalSweep * progress;
      canvas.drawArc(rect, startAngle, progressSweep, false, valuePaint);
    }

    @override
    bool shouldRepaint(covariant _SemiGaugePainter oldDelegate) {
      return oldDelegate.progress != progress ||
          oldDelegate.progressColor != progressColor;
    }
  }



            

    
