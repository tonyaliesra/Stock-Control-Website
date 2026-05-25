// new_order_page.dart
import 'package:flutter/material.dart';
import 'customer_add_page.dart';
import 'api.dart';

class NewOrderPage extends StatefulWidget {
  final DateTime initialDate;

  // düzenleme modu
  final bool isEdit;

  // mevcut sipariş verisi
  final Map<String, dynamic>? sale;

  const NewOrderPage({
    super.key,
    required this.initialDate,
    this.isEdit = false,
    this.sale,
  });

  @override
  State<NewOrderPage> createState() => _NewOrderPageState();
}

class _NewOrderPageState extends State<NewOrderPage> {
  // ---------- GENEL BİLGİLER ----------
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _paymentTypeController = TextEditingController();
  final TextEditingController _supplierController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

    bool _loadingSuppliers = false;
    String? _supplierError;
    List<Map<String, dynamic>> _suppliers = [];
    Map<String, dynamic>? _selectedSupplier;
  // ✅ Manuel eklenen şehirler (ülke bazlı)
  final Map<String, List<String>> _manualCitiesByCountry = {};

  DateTime _orderDate = DateTime.now();
  bool _paymentReceived = false;
  DateTime? _paymentDate;

  final List<String> _paymentTypes = [
    'Nakit',
    'Kredi Kartı',
    'Çek',
    'Banka Kartı',
    'Havale',
  ];
  String? _selectedPaymentType;

  // ------- MÜŞTERİ STATE -------
  bool _loadingCustomers = false;
  String? _customerError;
  List<Map<String, dynamic>> _customers = [];
  Map<String, dynamic>? _selectedCustomer;

  // ---------- ÜRÜN & KATEGORİ ----------
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _productController = TextEditingController();
  final TextEditingController _subCategoryController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final TextEditingController _totalController = TextEditingController();

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _products = [];
  List<String> _subCategories = [];

  Map<String, dynamic>? _selectedCategory;
  Map<String, dynamic>? _selectedProduct;
  String? _selectedSubCategory;

  bool _loadingCategories = false;
  bool _loadingProducts = false;
  bool _loadingSubCategories = false;

  double _unitPrice = 0.0; // satış fiyatı
  double _unitCost = 0.0; // maliyet
  int _quantity = 1;

  int _currentStock = 0;
  int _criticalStock = 0;

  // ---------- SATIŞ KANALI & LOKASYON ----------
  final List<String> _channels = [
    'Mağaza',
    'Online',
    'Telefon',
    'Pazar Yeri',
    'Diğer',
  ];
  final TextEditingController _channelController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _regionController = TextEditingController();

  List<String> _countries = [];
  bool _loadingCountries = false;

  List<Map<String, String>> _cities = [];
  bool _loadingCities = false;

  String? _selectedChannel;
  String? _selectedCountry;
  String? _selectedCity;
  String? _selectedRegion; // sadece reset için

  bool _saving = false;
String? _editingOrderId;
  // UI
  static const Color _primary = Color(0xFF315A67);

  @override
  void initState() {
    super.initState();

    _orderDate = widget.initialDate;
    _dateController.text = _formatDate(_orderDate);

    _qtyController.addListener(_recalcTotal);

    _loadCustomers();
    _loadSuppliers();
    _loadCategories();
    if (widget.isEdit && widget.sale != null) {
  _fillEditData(widget.sale!);
}
  }

  @override
  void dispose() {
    _dateController.dispose();
    _customerController.dispose();
    _paymentTypeController.dispose();
    _supplierController.dispose();
    _noteController.dispose();

    _categoryController.dispose();
    _productController.dispose();
    _subCategoryController.dispose();
    _qtyController.dispose();
    _totalController.dispose();

    _channelController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _regionController.dispose();

    super.dispose();
  }

  void _fillEditData(Map<String, dynamic> sale) {
  _editingOrderId = (sale['OrderID'] ?? sale['orderID'])?.toString();

  _orderDate =
      DateTime.tryParse((sale['OrderDate'] ?? sale['orderDate'])?.toString() ?? '') ??
      widget.initialDate;

  _dateController.text = _formatDate(_orderDate);

  final qty = sale['OrderQty'] ?? sale['orderQty'] ?? 1;
  _qtyController.text = qty.toString();
  _quantity = int.tryParse(qty.toString()) ?? 1;

  _paymentReceived =
      sale['PaymentReceived'] == true ||
      sale['paymentReceived'] == true ||
      sale['PaymentReceived'] == 1 ||
      sale['paymentReceived'] == 1;

  final paymentDateRaw = sale['PaymentDate'] ?? sale['paymentDate'];
  _paymentDate = paymentDateRaw != null
      ? DateTime.tryParse(paymentDateRaw.toString())
      : null;

  _selectedPaymentType = (sale['PaymentType'] ?? sale['paymentType'])?.toString();
  _paymentTypeController.text = _selectedPaymentType ?? '';

  _noteController.text = (sale['Note'] ?? sale['note'] ?? '').toString();

  _selectedChannel = (sale['Channel'] ?? sale['channel'])?.toString();
  _channelController.text = _selectedChannel ?? '';

  _selectedCountry = (sale['Country'] ?? sale['country'])?.toString();
  _countryController.text = _selectedCountry ?? '';

  _selectedCity = (sale['City'] ?? sale['city'])?.toString();
  _cityController.text = _selectedCity ?? '';

  _regionController.text = (sale['Region'] ?? sale['region'] ?? '').toString();

  final customerId = sale['CustomerID'] ?? sale['customerID'];
  final customerName = (sale['CustomerName'] ?? sale['customerName'] ?? '').toString();

  if (customerId != null) {
    _selectedCustomer = {
      'customerID': customerId,
      'firstName': customerName,
      'lastName': '',
    };
    _customerController.text = customerName.isEmpty ? 'Müşteri Seçiniz..' : customerName;
  }

  final categoryId = sale['CategoryID'] ?? sale['categoryID'];
  final categoryName = (sale['ProductCategory'] ?? sale['productCategory'] ?? '').toString();

  if (categoryId != null) {
    _selectedCategory = {
      'categoryID': categoryId,
      'categoryName': categoryName,
    };
    _categoryController.text = categoryName;
  }

  final productId = sale['ProductID'] ?? sale['productID'];
  final productName = (sale['ProductName'] ?? sale['productName'] ?? '').toString();

  _unitPrice = _asDouble(sale['Price'] ?? sale['price']);
  _unitCost = _asDouble(sale['UnitCost'] ?? sale['unitCost']);

  if (productId != null) {
    _selectedProduct = {
      'productID': productId,
      'name': productName,
      'salesPrice': _unitPrice,
      'costPrice': _unitCost,
    };
    _productController.text = productName;
  }

  _selectedSubCategory =
      (sale['ProductSubCategory'] ?? sale['productSubCategory'])?.toString();
  _subCategoryController.text = _selectedSubCategory ?? '';

_currentStock = 0;
_criticalStock = 0;

if (productId != null) {
  _loadEditProductStock((productId as num).toInt());
}

  _recalcTotal();
}

Future<void> _loadEditProductStock(int productId) async {
  try {
    final fresh = await Api.fetchProductById(productId);
    if (!mounted) return;

    final stockRaw = fresh['stockQty'] ?? fresh['StockQty'];
    final criticalRaw = fresh['criticalStock'] ?? fresh['CriticalStock'];

    final currentDbStock = stockRaw is num
        ? stockRaw.toInt()
        : int.tryParse('$stockRaw') ?? 0;

    final critical = criticalRaw is num
        ? criticalRaw.toInt()
        : int.tryParse('$criticalRaw') ?? 0;

    setState(() {
      // Düzenleme modunda eski sipariş zaten stoktan düşmüş olduğu için
      // kullanılabilir stok = mevcut stok + bu siparişin eski adedi
      _currentStock = currentDbStock;
      _criticalStock = critical;

      if (_selectedProduct != null) {
        _selectedProduct = {
          ..._selectedProduct!,
          'stockQty': _currentStock,
          'criticalStock': _criticalStock,
        };
      }
    });
  } catch (e) {
    debugPrint('Düzenleme için ürün stok bilgisi alınamadı: $e');
  }
}

  // --------- FORMAT/YARDIMCI ---------
  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _recalcTotal() {
    final q = int.tryParse(_qtyController.text) ?? 0;
    _quantity = q;
    final total = _unitPrice * q;
    _totalController.text = total.toStringAsFixed(2);
  }

  double _asDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().replaceAll(',', '.')) ?? 0.0;
}

  // --------- DATA YÜKLEME ---------
  Future<void> _loadCustomers() async {
    setState(() {
      _loadingCustomers = true;
      _customerError = null;
    });

    try {
      final rows = await Api.fetchCustomers();
      setState(() => _customers = rows);
    } catch (e) {
      setState(() => _customerError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingCustomers = false);
    }
  }

  Future<void> _loadSuppliers() async {
  setState(() {
    _loadingSuppliers = true;
    _supplierError = null;
  });

  try {
    final rows = await Api.fetchReportSuppliers();
    setState(() => _suppliers = rows);
  } catch (e) {
    setState(() => _supplierError = e.toString());
  } finally {
    if (mounted) setState(() => _loadingSuppliers = false);
  }
}

  Future<void> _loadCategories() async {
    setState(() => _loadingCategories = true);
    try {
      final rows = await Api.fetchCategories();
      setState(() => _categories = rows);
    } catch (_) {
      // istersen snackbar eklenir
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _loadProductsForCategory(int categoryId) async {
    setState(() {
      _loadingProducts = true;
      _products = [];
      _selectedProduct = null;
      _productController.clear();
      _unitPrice = 0;
      _unitCost = 0;
      _currentStock = 0;
      _criticalStock = 0;
      _recalcTotal();
    });

    try {
      final rows = await Api.fetchProducts(categoryId: categoryId);
      setState(() => _products = rows);
    } catch (_) {
      // istersen snackbar
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  Future<void> _loadSubCategoriesForCategory(int categoryId) async {
    setState(() {
      _loadingSubCategories = true;
      _subCategories = [];
      _selectedSubCategory = null;
      _subCategoryController.clear();
    });

    try {
      final rows = await Api.fetchSubCategories(categoryId);
      setState(() => _subCategories = rows);
    } catch (_) {
      // istersen snackbar
    } finally {
      if (mounted) setState(() => _loadingSubCategories = false);
    }
  }

  // --------- TARİH SEÇ ---------
  Future<void> _pickOrderDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _orderDate,
      firstDate: DateTime(2010),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _orderDate = picked;
        _dateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _pickPaymentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate ?? DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _paymentDate = picked);
    }
  }

  // --------- MÜŞTERİ SEÇ ---------
  Future<void> _openCustomerSelector() async {
    if (_loadingCustomers) return;

    String search = '';

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: StatefulBuilder(
              builder: (ctx, setModalState) {
                final filtered = _customers.where((c) {
                  final fullName =
                      '${c['firstName'] ?? ''} ${c['lastName'] ?? ''}'
                          .toLowerCase();
                  final phone = (c['phone'] ?? '').toString().toLowerCase();
                  final natId = (c['nationalId'] ?? '')
                      .toString()
                      .toLowerCase();
                  final text = '$fullName $phone $natId';
                  return text.contains(search.toLowerCase());
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sheetHeader(
                      title: 'Müşteri Seç',
                      subtitle: 'Arama yapıp müşteriyi seçebilirsin',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: TextField(
                        decoration: _inputDeco(
                          hint: 'Ara (isim, tel, TCKN)',
                          prefix: Icons.search,
                        ),
                        onChanged: (val) => setModalState(() => search = val),
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('Müşteri bulunamadı.'))
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (ctx, index) {
                                final c = filtered[index];
                                final fullName =
                                    '${c['firstName'] ?? ''} ${c['lastName'] ?? ''}'
                                        .trim();
                                final natId = (c['nationalId'] ?? '')
                                    .toString();
                                final phone = (c['phone'] ?? '').toString();

                                String extra = '';
                                if (natId.isNotEmpty && phone.isNotEmpty) {
                                  extra = '$natId • $phone';
                                } else if (natId.isNotEmpty) {
                                  extra = natId;
                                } else if (phone.isNotEmpty) {
                                  extra = phone;
                                }

                                return ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Color.fromARGB(
                                      25,
                                      49,
                                      90,
                                      103,
                                    ),
                                    child: Icon(Icons.person, color: _primary),
                                  ),
                                  title: Text(
                                    fullName.isEmpty ? 'İsimsiz' : fullName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: extra.isEmpty ? null : Text(extra),
                                  onTap: () => Navigator.pop(ctx, c),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedCustomer = result;
        final fullName =
            '${result['firstName'] ?? ''} ${result['lastName'] ?? ''}'.trim();
        _customerController.text = fullName.isEmpty
            ? 'Müşteri Seçiniz..'
            : fullName;
      });
    }
  }

  Future<void> _openSupplierSelector() async {
  if (_loadingSuppliers) return;

  String search = '';

  final result = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.70,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              final filtered = _suppliers.where((s) {
                final name = (s['name'] ?? '').toString().toLowerCase();
                return name.contains(search.toLowerCase());
              }).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sheetHeader(
                    title: 'Tedarikçi Seç',
                    subtitle: 'Arama yapıp tedarikçi seçebilirsin',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: TextField(
                      decoration: _inputDeco(
                        hint: 'Tedarikçi ara',
                        prefix: Icons.search,
                      ),
                      onChanged: (val) => setModalState(() => search = val),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('Tedarikçi bulunamadı.'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, index) {
                              final s = filtered[index];
                              final name = (s['name'] ?? '').toString();

                              return ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color.fromARGB(
                                    25,
                                    49,
                                    90,
                                    103,
                                  ),
                                  child: Icon(
                                    Icons.local_shipping_rounded,
                                    color: _primary,
                                  ),
                                ),
                                title: Text(
                                  name.isEmpty ? 'İsimsiz tedarikçi' : name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                onTap: () => Navigator.pop(ctx, s),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );

  if (result != null) {
    setState(() {
      _selectedSupplier = result;
      _supplierController.text = (result['name'] ?? '').toString();
    });
  }
}

  // --------- ÖDEME TÜRÜ SEÇ ---------
  Future<void> _openPaymentTypePicker() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHeader(
                title: 'Ödeme Türü',
                subtitle: 'Siparişin ödeme yöntemini seç',
              ),
              ..._paymentTypes.map(
                (p) => ListTile(
                  leading: const Icon(Icons.payments_rounded),
                  title: Text(p),
                  onTap: () => Navigator.pop(ctx, p),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedPaymentType = result;
        _paymentTypeController.text = result;
      });
    }
  }

  // --------- KATEGORİ/ÜRÜN/SUBCATEGORY SEÇ ---------
  Future<void> _openCategoryPicker() async {
  if (_loadingCategories) return;

  String search = '';

  final result = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.92,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              final filtered = _categories.where((c) {
                final name = (c['categoryName'] ?? '').toString().toLowerCase();
                return name.contains(search.toLowerCase());
              }).toList();

              return Column(
                children: [
                  _sheetHeader(
                    title: 'Kategori',
                    subtitle: 'Kategori adını yazarak arayabilirsin',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: TextField(
                      autofocus: true,
                      decoration: _inputDeco(
                        hint: 'Kategori ara',
                        prefix: Icons.search,
                      ),
                      onChanged: (val) {
                        setModalState(() => search = val);
                      },
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('Kategori bulunamadı.'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, i) {
                              final c = filtered[i];
                              return ListTile(
                                leading: const Icon(Icons.category_rounded),
                                title: Text(c['categoryName'] ?? ''),
                                onTap: () => Navigator.pop(ctx, c),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );

  if (result != null) {
    setState(() {
      _selectedCategory = result;
      _categoryController.text = result['categoryName'] ?? '';
    });

    final catId = result['categoryID'] as int;
    await _loadProductsForCategory(catId);
    await _loadSubCategoriesForCategory(catId);
  }
}

  Future<void> _openProductPicker() async {
  if (_loadingProducts || _products.isEmpty) return;

  String search = '';

  final result = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.92,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              final filtered = _products.where((p) {
                final name = (p['name'] ?? '').toString().toLowerCase();
                final code = (p['productCode'] ?? '').toString().toLowerCase();
                final query = search.toLowerCase();

                return name.contains(query) || code.contains(query);
              }).toList();

              return Column(
                children: [
                  _sheetHeader(
                    title: 'Ürün',
                    subtitle: 'Ürün adı veya ürün kodu ile arayabilirsin',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: TextField(
                      autofocus: true,
                      decoration: _inputDeco(
                        hint: 'Ürün ara',
                        prefix: Icons.search,
                      ),
                      onChanged: (val) {
                        setModalState(() => search = val);
                      },
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('Ürün bulunamadı.'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, i) {
                              final p = filtered[i];

                              final name = p['name'] ?? '';
                              final code = p['productCode'] ?? '';
                              final price = p['salesPrice'];
                              final stock = p['stockQty'];

                              final info = code.toString().isEmpty
                                  ? name
                                  : '$name ($code)';

                              return ListTile(
                                leading: const Icon(Icons.inventory_2_rounded),
                                title: Text(info),
                                subtitle: Text(
                                  'Satış: ${price ?? "-"} | Stok: ${stock ?? "-"}',
                                ),
                                onTap: () => Navigator.pop(ctx, p),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );

  if (result != null) {
    setState(() {
      _selectedProduct = result;
      _productController.text = result['name'] ?? '';

      final price = result['salesPrice'];
      final cost = result['costPrice'];
      final stock = result['stockQty'];
      final critical = result['criticalStock'];

      _unitPrice = price is num
          ? price.toDouble()
          : double.tryParse('$price') ?? 0;

      _unitCost = cost is num
          ? cost.toDouble()
          : double.tryParse('$cost') ?? 0;

      _currentStock = stock is num
          ? stock.toInt()
          : int.tryParse('$stock') ?? 0;

      _criticalStock = critical is num
          ? critical.toInt()
          : int.tryParse('$critical') ?? 0;

      _recalcTotal();
    });
  }
}

  Future<void> _openSubCategoryPicker() async {
    if (_loadingSubCategories || _subCategories.isEmpty) return;

    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            children: [
              _sheetHeader(title: 'Alt Kategori', subtitle: 'Alt kategori seç'),
              Expanded(
                child: ListView.separated(
                  itemCount: _subCategories.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final s = _subCategories[i];
                    return ListTile(
                      leading: const Icon(Icons.label_rounded),
                      title: Text(s),
                      onTap: () => Navigator.pop(ctx, s),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      isScrollControlled: true,
    );

    if (result != null) {
      setState(() {
        _selectedSubCategory = result;
        _subCategoryController.text = result;
      });
    }
  }

  // --------- KANAL & LOKASYON SEÇ ---------
  Future<void> _openChannelPicker() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetHeader(
                title: 'Satış Kanalı',
                subtitle: 'Siparişin geldiği kanalı seç',
              ),
              ..._channels.map(
                (c) => ListTile(
                  leading: const Icon(Icons.storefront_rounded),
                  title: Text(c),
                  onTap: () => Navigator.pop(ctx, c),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedChannel = result;
        _channelController.text = result;
      });
    }
  }

  // ✅ ÜLKE
  Future<void> _openCountryPicker() async {
    if (_loadingCountries) return;

    if (_countries.isEmpty) {
      setState(() => _loadingCountries = true);
      try {
        final list = await Api.fetchCountries();
        list.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        setState(() => _countries = list);
      } catch (e) {
        setState(() => _countries = const ['Türkiye']);
        _showSnack('Ülke listesi yüklenemedi. Şimdilik Türkiye: $e');
      } finally {
        if (mounted) setState(() => _loadingCountries = false);
      }
    }

    String search = '';
    final manual = TextEditingController();

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: StatefulBuilder(
              builder: (ctx, setModalState) {
                final filtered = _countries
                    .where(
                      (c) => c.toLowerCase().contains(search.toLowerCase()),
                    )
                    .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sheetHeader(
                      title: 'Ülke',
                      subtitle: 'Listeden seç veya manuel yaz',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: _inputDeco(
                                hint: 'Ülke ara',
                                prefix: Icons.search,
                              ),
                              onChanged: (val) =>
                                  setModalState(() => search = val),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 140,
                            child: TextField(
                              controller: manual,
                              decoration: _inputDeco(
                                hint: 'Manuel',
                                prefix: Icons.edit,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              final v = manual.text.trim();
                              if (v.isNotEmpty) Navigator.pop(ctx, v);
                            },
                            child: const Text('Seç'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('Ülke bulunamadı.'))
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (ctx, i) {
                                final c = filtered[i];
                                return ListTile(
                                  leading: const Icon(Icons.public_rounded),
                                  title: Text(c),
                                  onTap: () => Navigator.pop(ctx, c),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedCountry = result;
        _countryController.text = result;

        // ✅ ülke değişince şehir/reset
        _selectedCity = null;
        _cityController.clear();
        _selectedRegion = null;
        _regionController.clear();
        _cities = [];
      });
    }
  }

  // ✅ ŞEHİR
  Future<void> _openCityPicker() async {
    if (_selectedCountry == null) {
      _showSnack('Önce ülke seçiniz.');
      return;
    }
    if (_loadingCities) return;

    if (_cities.isEmpty) {
      setState(() => _loadingCities = true);
      try {
        final list = await Api.fetchCitiesByCountry(_selectedCountry!);
        setState(() => _cities = list);
      } catch (e) {
        _showSnack('Şehirler yüklenemedi: $e');
        return;
      } finally {
        if (mounted) setState(() => _loadingCities = false);
      }
    }

    String search = '';
    final manual = TextEditingController();

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: StatefulBuilder(
              builder: (ctx, setModalState) {
                final country = _selectedCountry!;
                final manualCities = (_manualCitiesByCountry[country] ?? [])
                    .map((c) => {'city': c, 'region': ''})
                    .toList();

                // API + manuel birleşsin
                final merged = [...manualCities, ..._cities];

                // tekrarları temizle
                final seen = <String>{};
                final dedup = <Map<String, String>>[];
                for (final m in merged) {
                  final city = (m['city'] ?? '').trim();
                  final key = city.toLowerCase();
                  if (city.isEmpty) continue;
                  if (seen.add(key)) dedup.add(m);
                }

                final filtered = dedup.where((m) {
                  final c = (m['city'] ?? '').toLowerCase();
                  return c.contains(search.toLowerCase());
                }).toList();

                return Column(
                  children: [
                    _sheetHeader(title: 'Şehir', subtitle: 'Şehir seç'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: _inputDeco(
                                hint: 'Şehir ara',
                                prefix: Icons.search,
                              ),
                              onChanged: (v) => setModalState(() => search = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 160,
                            child: TextField(
                              controller: manual,
                              decoration: _inputDeco(
                                hint: 'Manuel şehir',
                                prefix: Icons.edit,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              final v = manual.text.trim();
                              if (v.isEmpty) return;

                              final country = _selectedCountry!;
                              final list =
                                  (_manualCitiesByCountry[country] ?? []);

                              // aynı şehir tekrar eklenmesin
                              if (!list.any(
                                (x) => x.toLowerCase() == v.toLowerCase(),
                              )) {
                                list.add(v);
                                list.sort(
                                  (a, b) => a.toLowerCase().compareTo(
                                    b.toLowerCase(),
                                  ),
                                );
                                _manualCitiesByCountry[country] = list;
                              }

                              Navigator.pop(ctx, {'city': v, 'region': ''});
                            },
                            child: const Text('Seç'),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('Şehir bulunamadı.'))
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (ctx, i) {
                                final m = filtered[i];
                                return ListTile(
                                  leading: const Icon(
                                    Icons.location_city_rounded,
                                  ),
                                  title: Text(m['city'] ?? ''),
                                  onTap: () => Navigator.pop(ctx, m),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    if (result != null) {
      final city = (result['city'] ?? '').trim();
      setState(() {
        _selectedCity = city;
        _cityController.text = city;
      });
    }
  }

  // --------- KAYDET ---------
  Future<void> _saveOrder() async {
    if (_saving) return;

    if (_selectedCustomer == null) return _showSnack('Lütfen müşteri seçiniz.');
if (!widget.isEdit && _selectedSupplier == null) {
  return _showSnack('Lütfen tedarikçi seçiniz.');
}
    if (_selectedCategory == null)
      return _showSnack('Lütfen kategori seçiniz.');
    if (_selectedProduct == null) return _showSnack('Lütfen ürün seçiniz.');
    if (_selectedSubCategory == null || _selectedSubCategory!.isEmpty) {
      return _showSnack('Lütfen alt kategori seçiniz.');
    }
    if (_selectedChannel == null || _selectedChannel!.isEmpty) {
      return _showSnack('Lütfen satış kanalı seçiniz.');
    }
    if (_quantity <= 0) return _showSnack('Lütfen adet giriniz.');
 if (!widget.isEdit && _quantity > _currentStock) {
  return _showSnack(
    'Yetersiz stok. Mevcut: $_currentStock, istenen: $_quantity',
  );
}
    if (_selectedCountry == null || _selectedCity == null) {
      return _showSnack('Lütfen ülke ve şehir seçiniz.');
    }

    final sales = _unitPrice * _quantity;
    final costOfSales = _unitCost * _quantity;
    final profit = sales - costOfSales;

    _totalController.text = sales.toStringAsFixed(2);
    final orderId = widget.isEdit
    ? _editingOrderId!
    : 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    final body = <String, dynamic>{
      'orderID': orderId,
      'orderDate': _orderDate.toIso8601String(),
      'unitCost': _unitCost,
      'price': _unitPrice,
      'orderQty': _quantity,
      'costOfSales': costOfSales,
      'sales': sales,
      'profit': profit,
      'channel': _selectedChannel ?? '',
      'promotionName': '',
      'productName': _selectedProduct!['name'] ?? '',
      'manufacturer': '',
      'productSubCategory': _selectedSubCategory ?? '',
      'categoryID': _selectedCategory!['categoryID'],
      'customerID': _selectedCustomer?['customerID'],
      'supplierID': _selectedSupplier?['id'],
      'region': _regionController.text.trim(),
      'city': _selectedCity ?? '',
      'country': _selectedCountry ?? '',
      'productID': _selectedProduct!['productID'],
      'paymentReceived': _paymentReceived,
      'paymentDate': _paymentReceived && _paymentDate != null
          ? _paymentDate!.toIso8601String()
          : null,
      'note': _noteController.text.trim(),
      'paymentType': _selectedPaymentType,
    };

    try {
      setState(() => _saving = true);
if (widget.isEdit) {
  await Api.updateSale(orderId, body);
} else {
  await Api.createSale(body);
}

_showSnack(widget.isEdit
    ? 'Sipariş başarıyla güncellendi.'
    : 'Sipariş başarıyla kaydedildi.');

if (widget.isEdit) {
  Navigator.of(context).pop(true);
  return;
}

      final remaining = _currentStock - _quantity;
      _currentStock = remaining;

      if (remaining <= _criticalStock) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Kritik Stok Uyarısı'),
            content: Text(
              'Bu ürünün kalan stoğu $remaining.\n'
              'Kritik stok seviyesine düştü (kritik: $_criticalStock).',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop(_orderDate);
                },
                child: const Text('Tamam'),
              ),
            ],
          ),
        );
      } else {
        // ignore: use_build_context_synchronously
        Navigator.of(context).pop(_orderDate);
      }
    } catch (e) {
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openAddCustomer() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomerAddSheet()),
    );
  }

  // --------- BUILD ---------
  @override
  Widget build(BuildContext context) {
    final paymentDateStr = _paymentDate == null
        ? 'Seçilmedi'
        : _formatDate(_paymentDate!);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Sipariş Düzenle' : 'Yeni Sipariş'),
        backgroundColor: _primary,
        actions: [
          IconButton(
            tooltip: 'Müşteri Ekle',
            onPressed: _openAddCustomer,
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 2,
              ),
              onPressed: _saving ? null : _saveOrder,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                           widget.isEdit ? 'SİPARİŞİ GÜNCELLE' : 'SİPARİŞ EKLE',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
        ),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sectionCard(
                      title: 'Genel Bilgiler',
                      icon: Icons.receipt_long_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _pickerField(
                            controller: _dateController,
                            label: 'Tarih',
                            hint: 'Tarih seç',
                            icon: Icons.event_rounded,
                            onTap: _pickOrderDate,
                          ),
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _customerController,
                            label: 'Müşteri',
                            hint: 'Müşteri seç',
                            icon: Icons.person_rounded,
                            onTap: _openCustomerSelector,
                            trailing: _loadingCustomers
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          if (_customerError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Müşteriler yüklenemedi: $_customerError',
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _paymentTypeController,
                            label: 'Ödeme Türü',
                            hint: 'Ödeme türü seç',
                            icon: Icons.payments_rounded,
                            onTap: _openPaymentTypePicker,
                          ),
                          const SizedBox(height: 8),
                          _pickerField(
                          controller: _supplierController,
                          label: 'Tedarikçi',
                          hint: 'Tedarikçi seç',
                          icon: Icons.local_shipping_rounded,
                          onTap: _openSupplierSelector,
                          trailing: _loadingSuppliers
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.chevron_right_rounded),
                        ),
                        if (_supplierError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Tedarikçiler yüklenemedi: $_supplierError',
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                          SwitchListTile(
                            value: _paymentReceived,
                            onChanged: (v) {
                              setState(() {
                                _paymentReceived = v;
                                if (!_paymentReceived) _paymentDate = null;
                              });
                            },
                            contentPadding: EdgeInsets.zero,
                            activeColor: _primary,
                            title: const Text(
                              'Ödeme alındı',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: const Text('Ödeme durumunu işaretle'),
                          ),
                          if (_paymentReceived) ...[
                            const SizedBox(height: 6),
                            _miniActionTile(
                              icon: Icons.event_available_rounded,
                              title: 'Ödeme Tarihi',
                              subtitle: paymentDateStr,
                              onTap: _pickPaymentDate,
                            ),
                          ],
                          const SizedBox(height: 10),
                          _multilineField(
                            controller: _noteController,
                            label: 'Açıklama',
                            hint: 'Not ekle...',
                            icon: Icons.notes_rounded,
                            maxLines: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'Ürün & Kategori',
                      icon: Icons.inventory_2_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _pickerField(
                            controller: _categoryController,
                            label: 'Kategori',
                            hint: 'Kategori seç',
                            icon: Icons.category_rounded,
                            onTap: _openCategoryPicker,
                            trailing: _loadingCategories
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _productController,
                            label: 'Ürün',
                            hint: 'Ürün seç',
                            icon: Icons.shopping_bag_rounded,
                            onTap: _openProductPicker,
                            trailing: _loadingProducts
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _subCategoryController,
                            label: 'Alt Kategori',
                            hint: 'Alt kategori seç',
                            icon: Icons.label_rounded,
                            onTap: _openSubCategoryPicker,
                            trailing: _loadingSubCategories
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          if (_selectedProduct != null) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _pill(
                                  icon: Icons.warehouse_rounded,
                                  text: 'Stok: $_currentStock',
                                  tone: _primary,
                                ),
                                _pill(
                                  icon: Icons.warning_amber_rounded,
                                  text: 'Kritik: $_criticalStock',
                                  tone: const Color(0xFF7E1B1B),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _field(
                                  controller: _qtyController,
                                  label: 'Adet',
                                  hint: '1',
                                  icon: Icons.exposure_plus_1_rounded,
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _field(
                                  controller: _totalController,
                                  label: 'Toplam (Satış)',
                                  hint: '0,00',
                                  icon: Icons.attach_money_rounded,
                                  readOnly: true,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'Satış Kanalı & Lokasyon',
                      icon: Icons.public_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _pickerField(
                            controller: _channelController,
                            label: 'Satış Kanalı',
                            hint: 'Kanal seç',
                            icon: Icons.storefront_rounded,
                            onTap: _openChannelPicker,
                          ),
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _countryController,
                            label: 'Ülke',
                            hint: 'Ülke seç',
                            icon: Icons.public_rounded,
                            onTap: _openCountryPicker,
                            trailing: _loadingCountries
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          const SizedBox(height: 10),
                          _pickerField(
                            controller: _cityController,
                            label: 'Şehir',
                            hint: 'Şehir seç',
                            icon: Icons.location_city_rounded,
                            onTap: _openCityPicker,
                            trailing: _loadingCities
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                          const SizedBox(height: 10),
                          _multilineField(
                            controller: _regionController,
                            label: 'Adres',
                            hint: 'Adres / Bölge',
                            icon: Icons.location_on_rounded,
                            maxLines: 2,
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
  }

  /* ===================== UI HELPERS ===================== */

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
        border: Border.all(color: Colors.black12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: _primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _pickerField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final value = controller.text.trim();

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: _inputDeco(
          label: label,
          hint: hint,
          prefix: icon,
          suffixWidget: trailing ?? const Icon(Icons.chevron_right_rounded),
        ),
        child: Text(
          value.isEmpty ? hint : value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: value.isEmpty ? Colors.black38 : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      decoration: _inputDeco(label: label, hint: hint, prefix: icon),
    );
  }

  Widget _multilineField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 3,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: _inputDeco(label: label, hint: hint, prefix: icon),
    );
  }

  InputDecoration _inputDeco({
    String? label,
    String? hint,
    required IconData prefix,
    Widget? suffixWidget,
  }) {
    return InputDecoration(
      isDense: true, // ✅ compact
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      prefixIcon: Icon(prefix, size: 20),

      // ✅ suffix'i direkt ver
      suffixIcon: suffixWidget,
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black12.withOpacity(0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black12.withOpacity(0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _primary.withOpacity(0.65), width: 1.4),
      ),

      // ✅ yükseklik
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  Widget _sheetHeader({required String title, required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          Container(height: 1, color: Colors.black12.withOpacity(0.12)),
        ],
      ),
    );
  }

  Widget _miniActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _primary.withOpacity(0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Colors.black54)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String text,
    required Color tone,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tone.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tone),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontWeight: FontWeight.w900, color: tone),
          ),
        ],
      ),
    );
  }
}
