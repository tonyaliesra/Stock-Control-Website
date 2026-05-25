import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Api {
  // Web (Chrome) → 127.0.0.1 (localhost bazen ::1 yüzünden takılabiliyor)
  // Android Emulator → 10.0.2.2
  static final String base = kIsWeb
      ? 'http://127.0.0.1:5009'
      : 'http://10.0.2.2:5009';

  static const _jsonHeaders = {'Content-Type': 'application/json'};

  static const Duration _t15 = Duration(seconds: 15);
  static const Duration _t30 = Duration(seconds: 30);
  static const Duration _t60 = Duration(seconds: 60);

  static List<Map<String, dynamic>> _asListOfMap(dynamic decoded) {
    final List data = (decoded is List)
        ? decoded
        : (decoded['data'] as List? ?? []);
    return data
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // ----------------------------------------------------------
  // TÜM SATIŞLAR  (⚠️ büyüyünce yavaşlar)
  // GET /api/sales
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchSales() async {
    final url = Uri.parse('$base/api/sales');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t60);

      debugPrint("STATUS => ${r.statusCode}");
      final bodyPreview = r.body.substring(
        0,
        r.body.length > 200 ? 200 : r.body.length,
      );
      debugPrint("BODY first 200 => $bodyPreview");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // SATIŞLAR — TARİH ARALIĞI (Takvim için önerilen)
  // GET /api/sales/range?start=YYYY-MM-DD&end=YYYY-MM-DD
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchSalesRange({
    required String startIso,
    required String endIso,
  }) async {
    final url = Uri.parse('$base/api/sales/range?start=$startIso&end=$endIso');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t30);

      debugPrint("STATUS => ${r.statusCode}");
      final bodyPreview = r.body.substring(
        0,
        r.body.length > 200 ? 200 : r.body.length,
      );
      debugPrint("BODY first 200 => $bodyPreview");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // TEDARİKÇİLER — GET /api/suppliers
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchSuppliers({
    String? search,
    String? sort,
  }) async {
    final params = <String>[];

    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    if (sort != null && sort.isNotEmpty) {
      params.add('sort=$sort');
    }

    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final url = Uri.parse('$base/api/suppliers$query');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // TEDARİKÇİ EKLE — POST /api/suppliers
  // ----------------------------------------------------------
  static Future<void> addSupplier({
    required String name,
    String? phone,
    String? address,
  }) async {
    final url = Uri.parse('$base/api/suppliers');
    final body = jsonEncode({"name": name, "phone": phone, "address": address});

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);
      if (r.statusCode == 200 || r.statusCode == 201) return;
      throw Exception('Tedarikçi eklenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // TEDARİKÇİ GÜNCELLE — PUT /api/suppliers/{id}
  // ----------------------------------------------------------
  static Future<void> updateSupplier({
    required int id,
    required String name,
    String? phone,
    String? address,
  }) async {
    final url = Uri.parse('$base/api/suppliers/$id');

    final body = jsonEncode({"name": name, "phone": phone, "address": address});

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Tedarikçi bulunamadı');

      throw Exception('Tedarikçi güncellenemedi [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // TEDARİKÇİ SİL — DELETE /api/suppliers/{id}
  // ----------------------------------------------------------
  static Future<void> deleteSupplier(int supplierId) async {
    final url = Uri.parse('$base/api/suppliers/$supplierId');

    try {
      final r = await http.delete(url).timeout(_t15);
      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Tedarikçi bulunamadı');
      throw Exception('Silme başarısız [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // SATIŞLAR — TARİHE GÖRE
  // GET /api/sales/by-date?date=YYYY-MM-DD
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchSalesByDate(
    DateTime date,
  ) async {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final dateStr = '$y-$m-$d';

    final url = Uri.parse('$base/api/sales/by-date?date=$dateStr');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // SATIŞLAR — TARİHE GÖRE (ISO string)
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchSalesByDateIso(
    String isoDate,
  ) async {
    final url = Uri.parse('$base/api/sales/by-date?date=$isoDate');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // REGISTER — POST /api/users
  // ----------------------------------------------------------
  static Future<void> registerUser({
    required String email,
    required String phone,
    required String userName,
    required String businessName,
    required String password,
  }) async {
    final url = Uri.parse('$base/api/users');

    final body = jsonEncode({
      "email": email,
      "phone": phone,
      "userName": userName,
      "businessName": businessName,
      "password": password,
    });

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);
      if (r.statusCode == 200 || r.statusCode == 201) return;
      throw Exception('Kayıt başarısız [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // LOGIN — POST /api/login
  // ----------------------------------------------------------
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$base/api/login');

    try {
      final r = await http
          .post(
            url,
            headers: _jsonHeaders,
            body: jsonEncode({"email": email, "password": password}),
          )
          .timeout(_t15);

      if (r.statusCode == 200) {
        return jsonDecode(r.body) as Map<String, dynamic>;
      } else if (r.statusCode == 401) {
        throw Exception('E-posta veya şifre hatalı');
      } else {
        throw Exception('Giriş başarısız [${r.statusCode}]: ${r.body}');
      }
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // MÜŞTERİ GÜNCELLE — PUT /api/customers/{id}
  // ----------------------------------------------------------
  static Future<void> updateCustomer(
    int id, {
    required String firstName,
    required String lastName,
    String? nationalId,
    String? phone,
    String? address,
  }) async {
    final url = Uri.parse('$base/api/customers/$id');

    final body = jsonEncode({
      "firstName": firstName,
      "lastName": lastName,
      "nationalId": nationalId,
      "phone": phone,
      "address": address,
    });

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Müşteri bulunamadı');
      throw Exception('Müşteri güncellenemedi [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // MÜŞTERİLER — GET /api/customers
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchCustomers({
    String? search,
    String? sort,
  }) async {
    final params = <String>[];

    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    if (sort != null && sort.isNotEmpty) {
      params.add('sort=$sort');
    }

    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final url = Uri.parse('$base/api/customers$query');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // MÜŞTERİ EKLE — POST /api/customers
  // ----------------------------------------------------------
  static Future<void> addCustomer({
    required String firstName,
    required String lastName,
    String? nationalId,
    String? phone,
    String? address,
  }) async {
    final url = Uri.parse('$base/api/customers');

    final body = jsonEncode({
      "firstName": firstName,
      "lastName": lastName,
      "nationalId": nationalId,
      "phone": phone,
      "address": address,
    });

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);
      if (r.statusCode == 200 || r.statusCode == 201) return;
      throw Exception('Müşteri eklenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // MÜŞTERİ SİL — DELETE /api/customers/{id}
  // ----------------------------------------------------------
  static Future<void> deleteCustomer(int customerId) async {
    final url = Uri.parse('$base/api/customers/$customerId');

    try {
      final r = await http.delete(url).timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Müşteri bulunamadı');

      throw Exception('Silme başarısız [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİLER — TOPLAM ÜRÜN SAYISI
  // ----------------------------------------------------------
  static Future<int> fetchTotalProductCount() async {
    final url = Uri.parse('$base/api/categories/summary');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body) as Map<String, dynamic>;
        return (data['totalProducts'] ?? 0) as int;
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİLER — LİSTE
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchCategories() async {
    final url = Uri.parse('$base/api/categories');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİ EKLE — POST /api/categories
  // ----------------------------------------------------------
  static Future<void> addCategory({
    required String categoryName,
    String? imageUrl,
    String? subCategoryName,
  }) async {
    final url = Uri.parse('$base/api/categories');

    final body = jsonEncode({
      "categoryName": categoryName,
      "imageUrl": imageUrl,
      "subCategoryName": subCategoryName,
    });

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);
      if (r.statusCode == 200 || r.statusCode == 201) return;
      throw Exception('Kategori eklenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİ GÜNCELLE — PUT /api/categories/{id}
  // ----------------------------------------------------------
  static Future<void> updateCategory({
    required int categoryId,
    required String categoryName,
    String? imageUrl,
    String? subCategoryName,
  }) async {
    final url = Uri.parse('$base/api/categories/$categoryId');

    final body = jsonEncode({
      "categoryName": categoryName,
      "imageUrl": imageUrl,
      "subCategoryName": subCategoryName,
    });

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: body)
          .timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Kategori bulunamadı');

      throw Exception('Kategori güncellenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİ SİL — DELETE /api/categories/{id}
  // ----------------------------------------------------------
  static Future<void> deleteCategory(int categoryId) async {
    final url = Uri.parse('$base/api/categories/$categoryId');

    try {
      final r = await http.delete(url).timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Kategori bulunamadı');
      if (r.statusCode == 400) throw Exception(r.body);

      throw Exception('Kategori silinemedi [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ALT KATEGORİLER — GET /api/categories/{id}/subcategories
  // ----------------------------------------------------------
  static Future<List<String>> fetchSubCategories(int categoryId) async {
    final uri = Uri.parse('$base/api/categories/$categoryId/subcategories');

    try {
      final r = await http.get(uri).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
        return [];
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KATEGORİYE AİT ÜRÜNLER — GET /api/categories/{id}/products
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchCategoryProducts(
    int categoryId,
  ) async {
    final uri = Uri.parse('$base/api/categories/$categoryId/products');

    try {
      final r = await http.get(uri).timeout(_t15);

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // YENİ SATIŞ EKLE — POST /api/sales
  // ----------------------------------------------------------
  static Future<void> createSale(Map<String, dynamic> bodyMap) async {
    final url = Uri.parse('$base/api/sales');

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      if (r.statusCode == 200 || r.statusCode == 201) return;

      if (r.body.isNotEmpty) throw Exception(r.body);
      throw Exception('Sipariş kaydedilemedi [${r.statusCode}]');
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  static Future<void> updateSale(
    String orderId,
    Map<String, dynamic> bodyMap,
  ) async {
    final url = Uri.parse('$base/api/sales/${Uri.encodeComponent(orderId)}');

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      if (r.statusCode == 200) return;

      if (r.statusCode == 404) {
        throw Exception('Sipariş bulunamadı.');
      }

      if (r.body.isNotEmpty) throw Exception(r.body);
      throw Exception('Sipariş güncellenemedi [${r.statusCode}]');
    } catch (e) {
      throw Exception('Bağlantı veya güncelleme hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // SİPARİŞ İPTAL — DELETE /api/sales/{orderId}
  // ----------------------------------------------------------
  static Future<void> cancelSale(String orderId) async {
    final url = Uri.parse('$base/api/sales/${Uri.encodeComponent(orderId)}');

    try {
      final r = await http.delete(url).timeout(_t15);

      if (r.statusCode == 200) return;

      if (r.statusCode == 404) {
        throw Exception('Sipariş bulunamadı.');
      }

      if (r.body.isNotEmpty) throw Exception(r.body);
      throw Exception('Sipariş iptal edilemedi [${r.statusCode}]');
    } catch (e) {
      throw Exception('Bağlantı veya iptal hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÜRÜNLER — LİSTE
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchProducts({
    String? search,
    int? categoryId,
    String? sort,
  }) async {
    final params = <String>[];

    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    if (categoryId != null && categoryId > 0) {
      params.add('categoryId=$categoryId');
    }
    if (sort != null && sort.isNotEmpty) {
      params.add('sort=$sort');
    }

    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final url = Uri.parse('$base/api/products$query');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  static Future<Map<String, dynamic>> fetchProductById(int productId) async {
    final url = Uri.parse('$base/api/products/$productId');

    try {
      final r = await http.get(url).timeout(_t15);

      if (r.statusCode == 200) {
        return Map<String, dynamic>.from(jsonDecode(r.body));
      }

      if (r.statusCode == 404) throw Exception('Ürün bulunamadı');

      throw Exception('Ürün detayı alınamadı [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÜRÜN EKLE
  // ----------------------------------------------------------
  static Future<void> addProduct(Map<String, dynamic> bodyMap) async {
    final url = Uri.parse('$base/api/products');

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      if (r.statusCode == 200 || r.statusCode == 201) return;

      throw Exception('Ürün eklenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÜRÜN GÜNCELLE
  // ----------------------------------------------------------
  static Future<void> updateProduct(
    int productId,
    Map<String, dynamic> bodyMap,
  ) async {
    final url = Uri.parse('$base/api/products/$productId');

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Ürün bulunamadı');

      throw Exception('Ürün güncellenemedi [${r.statusCode}] - ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÜRÜN SİL
  // ----------------------------------------------------------
  static Future<void> deleteProduct(int productId) async {
    final url = Uri.parse('$base/api/products/$productId');

    try {
      final r = await http.delete(url).timeout(_t15);

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Ürün bulunamadı');
      if (r.statusCode == 400) throw Exception(r.body);

      throw Exception('Ürün silinemedi [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // STOK ÖZETİ — KATEGORİ BAZLI
  // GET /api/stock/by-category?metric=...
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchStockByCategory(
    String metric,
  ) async {
    final url = Uri.parse('$base/api/stock/by-category?metric=$metric');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // KRİTİK STOKTAKİ ÜRÜNLER — GET /api/stock/critical-products
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchCriticalStockProducts() async {
    final url = Uri.parse('$base/api/stock/critical-products');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // LOKASYONLAR — ÜLKELER
  // ----------------------------------------------------------
  static Future<List<String>> fetchCountries({String? search}) async {
    String query = '';
    if (search != null && search.trim().isNotEmpty) {
      query = '?q=${Uri.encodeQueryComponent(search.trim())}';
    }

    final url = Uri.parse('$base/api/locations/countries$query');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);

        if (decoded is List && decoded.isNotEmpty && decoded.first is String) {
          return decoded.map((e) => e.toString()).toList();
        }

        if (decoded is List) {
          return decoded
              .map((e) {
                if (e is Map) {
                  return (e['country'] ?? e['Country'] ?? '').toString();
                }
                return e.toString();
              })
              .where((s) => s.trim().isNotEmpty)
              .toList();
        }

        return [];
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // LOKASYONLAR — SEÇİLEN ÜLKENİN ŞEHİR + BÖLGELERİ
  // ----------------------------------------------------------
  static Future<List<Map<String, String>>> fetchCitiesByCountry(
    String country, {
    String? search,
  }) async {
    final params = <String>['country=${Uri.encodeQueryComponent(country)}'];

    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }

    final url = Uri.parse('$base/api/locations/cities?${params.join('&')}');

    try {
      final r = await http.get(url).timeout(_t15);
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        final list = (decoded is List)
            ? decoded
            : (decoded['data'] as List? ?? []);
        return list
            .map<Map<String, String>>(
              (e) => {
                'city': ((e['city'] ?? e['City']) ?? '').toString(),
                'region': ((e['region'] ?? e['Region']) ?? '').toString(),
              },
            )
            .toList();
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEMELER — BEKLEYEN  GET /api/payments/pending
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchPendingPayments() async {
    final url = Uri.parse('$base/api/payments/pending');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEMELER — YAPILAN  GET /api/payments/done
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchDonePayments() async {
    final url = Uri.parse('$base/api/payments/done');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }
      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEME EKLE  POST /api/payments
  // ----------------------------------------------------------
  static Future<void> createPayment(Map<String, dynamic> bodyMap) async {
    final url = Uri.parse('$base/api/payments');
    debugPrint("POST => $url");
    debugPrint("BODY => ${jsonEncode(bodyMap)}");

    try {
      final r = await http
          .post(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200 || r.statusCode == 201) return;

      throw Exception('Ödeme eklenemedi [${r.statusCode}]: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEME GÜNCELLE  PUT /api/payments/{id}
  // ----------------------------------------------------------
  static Future<void> updatePayment(
    int id,
    Map<String, dynamic> bodyMap,
  ) async {
    final url = Uri.parse('$base/api/payments/$id');
    debugPrint("PUT => $url");
    debugPrint("BODY => ${jsonEncode(bodyMap)}");

    try {
      final r = await http
          .put(url, headers: _jsonHeaders, body: jsonEncode(bodyMap))
          .timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) return;

      throw Exception(
        r.body.isNotEmpty ? r.body : 'Ödeme güncellenemedi [${r.statusCode}]',
      );
    } catch (e) {
      throw Exception('Bağlantı veya kayıt hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEMEYİ YAPILDI İŞARETLE  PUT /api/payments/{id}/done
  // ----------------------------------------------------------
  static Future<void> markPaymentDone(int id) async {
    final url = Uri.parse('$base/api/payments/$id/done');
    debugPrint("PUT => $url");

    try {
      final r = await http.put(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) return;

      throw Exception(
        r.body.isNotEmpty ? r.body : 'İşaretleme başarısız [${r.statusCode}]',
      );
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEMEYİ BEKLEYENE GERİ AL  PUT /api/payments/{id}/undo
  // ----------------------------------------------------------
  static Future<void> undoPayment(int id) async {
    final url = Uri.parse('$base/api/payments/$id/undo');
    debugPrint("PUT => $url");

    try {
      final r = await http.put(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) return;

      throw Exception(
        r.body.isNotEmpty ? r.body : 'Geri alma başarısız [${r.statusCode}]',
      );
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // ÖDEME SİL  DELETE /api/payments/{id}
  // ----------------------------------------------------------
  static Future<void> deletePayment(int id) async {
    final url = Uri.parse('$base/api/payments/$id');
    debugPrint("DELETE => $url");

    try {
      final r = await http.delete(url).timeout(_t15);
      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) return;
      if (r.statusCode == 404) throw Exception('Ödeme bulunamadı');

      throw Exception(
        r.body.isNotEmpty ? r.body : 'Silme başarısız [${r.statusCode}]',
      );
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // UYARILAR — ÖDEME SAYISI
  // GET /api/warnings/payments/count
  // ----------------------------------------------------------
  static Future<int> fetchPaymentWarningCount() async {
    final url = Uri.parse('$base/api/warnings/payments/count');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        return data['count'] ?? 0;
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // UYARILAR — ÖDEME DETAYLARI
  // GET /api/warnings/payments
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchPaymentWarnings() async {
    final url = Uri.parse('$base/api/warnings/payments');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // UYARILAR — SIFIR STOK SAYISI
  // GET /api/warnings/stocks/count
  // ----------------------------------------------------------
  static Future<int> fetchZeroStockWarningCount() async {
    final url = Uri.parse('$base/api/warnings/stocks/count');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        return data['count'] ?? 0;
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // ----------------------------------------------------------
  // UYARILAR — SIFIR STOK DETAYLARI
  // GET /api/warnings/stocks
  // ----------------------------------------------------------
  static Future<List<Map<String, dynamic>>> fetchZeroStockWarnings() async {
    final url = Uri.parse('$base/api/warnings/stocks');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchPaymentsRange({
    required String startIso, // YYYY-MM-DD
    required String endIso, // YYYY-MM-DD
  }) async {
    // Backend’de range yok → pending + done birleşimi
    final pending = await fetchPendingPayments();
    final done = await fetchDonePayments();

    final all = <Map<String, dynamic>>[
      ...List<Map<String, dynamic>>.from(pending),
      ...List<Map<String, dynamic>>.from(done),
    ];

    DateTime? parseIso(dynamic v) {
      if (v == null) return null;
      final s = v.toString();
      if (s.isEmpty) return null;
      final d = DateTime.tryParse(s);
      return d?.toLocal();
    }

    final start = DateTime.parse('$startIso 00:00:00').toLocal();
    final end = DateTime.parse('$endIso 23:59:59').toLocal();

    final filtered = all.where((p) {
      final dt = parseIso(p['paymentDate'] ?? p['PaymentDate']);
      if (dt == null) return false;
      return !dt.isBefore(start) && !dt.isAfter(end);
    }).toList();

    return filtered;
  }

  static Future<Map<String, dynamic>> fetchWarehouseSummary({
    String? search,
    String? warehouse,
    String? status,
  }) async {
    final queryParams = {
      if (search != null && search.isNotEmpty) 'search': search,
      if (warehouse != null && warehouse != 'Tümü') 'warehouse': warehouse,
      if (status != null && status != 'Tümü') 'status': status,
    };

    final uri = Uri.parse(
      '$base/api/stock/warehouse-summary',
    ).replace(queryParameters: queryParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    } else {
      throw Exception('Depo özet verileri alınamadı: ${response.body}');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchWarehouses() async {
    final uri = Uri.parse('$base/api/stock/warehouses');
    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    } else {
      throw Exception('Depo listesi alınamadı: ${response.body}');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchWarehouseStocks({
    String? search,
    String? warehouse,
    String? status,
    int page = 1,
    int pageSize = 100,
  }) async {
    final queryParams = {
      if (search != null && search.isNotEmpty) 'search': search,
      if (warehouse != null && warehouse != 'Tümü') 'warehouse': warehouse,
      if (status != null && status != 'Tümü') 'status': status,
      'page': page.toString(),
      'pageSize': pageSize.toString(),
    };

    final uri = Uri.parse(
      '$base/api/stock/warehouse-stocks',
    ).replace(queryParameters: queryParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    } else {
      throw Exception('Depo stok verileri alınamadı: ${response.body}');
    }
  }

  static Future<void> createWarehouse({
    required String name,
    required String code,
    String? location,
  }) async {
    final uri = Uri.parse('$base/api/stock/warehouses');

    final body = jsonEncode({
      'warehouseName': name,
      'warehouseCode': code,
      'address': location,
    });

    final response = await http
        .post(uri, headers: _jsonHeaders, body: body)
        .timeout(_t15);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return;
    } else {
      throw Exception('Depo eklenemedi: ${response.body}');
    }
  }

  static Future<int> fetchWarehouseWarningCount() async {
    final url = Uri.parse('$base/api/warnings/warehouses/count');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        return data['count'] ?? 0;
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchWarehouseWarnings() async {
    final url = Uri.parse('$base/api/warnings/warehouses');
    debugPrint("GET => $url");

    try {
      final r = await http.get(url).timeout(_t15);

      debugPrint("STATUS => ${r.statusCode}");
      debugPrint("BODY => ${r.body}");

      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        return _asListOfMap(decoded);
      }

      throw Exception('API ${r.statusCode}: ${r.body}');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  static Future<Map<String, dynamic>> fetchReportKpis({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? paymentMethod,
    String? paymentType,
    int? customerId,
    int? supplierId,
    int? warehouseId,
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null)
      queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
    if (category != null && category.isNotEmpty && category != 'Tümü') {
      queryParams['category'] = category;
    }
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      queryParams['paymentMethod'] = paymentMethod;
    }
    if (paymentType != null && paymentType.isNotEmpty) {
      queryParams['paymentType'] = paymentType;
    }
    if (customerId != null) queryParams['customerId'] = customerId.toString();
    if (supplierId != null) queryParams['supplierId'] = supplierId.toString();
    if (warehouseId != null)
      queryParams['warehouseId'] = warehouseId.toString();

    final url = Uri.parse(
      '$base/api/reports/kpis',
    ).replace(queryParameters: queryParams);

    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('API ${r.statusCode}: ${r.body}');
    }

    return Map<String, dynamic>.from(jsonDecode(r.body));
  }

  static Future<Map<String, dynamic>> fetchReportPerformance({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? paymentMethod,
    String? paymentType,
    int? customerId,
    int? supplierId,
    int? warehouseId,
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null)
      queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
    if (category != null && category.isNotEmpty && category != 'Tümü') {
      queryParams['category'] = category;
    }
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      queryParams['paymentMethod'] = paymentMethod;
    }
    if (paymentType != null && paymentType.isNotEmpty) {
      queryParams['paymentType'] = paymentType;
    }
    if (customerId != null) queryParams['customerId'] = customerId.toString();
    if (supplierId != null) queryParams['supplierId'] = supplierId.toString();
    if (warehouseId != null)
      queryParams['warehouseId'] = warehouseId.toString();

    final url = Uri.parse(
      '$base/api/reports/performance',
    ).replace(queryParameters: queryParams);

    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Performance verileri alınamadı: ${r.body}');
    }

    return Map<String, dynamic>.from(jsonDecode(r.body));
  }

  static Future<List<Map<String, dynamic>>> fetchTopProducts({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? paymentMethod,
    String? paymentType,
    int? customerId,
    int? supplierId,
    int? warehouseId,
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null)
      queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
    if (category != null && category.isNotEmpty && category != 'Tümü') {
      queryParams['category'] = category;
    }
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      queryParams['paymentMethod'] = paymentMethod;
    }
    if (paymentType != null && paymentType.isNotEmpty) {
      queryParams['paymentType'] = paymentType;
    }
    if (customerId != null) queryParams['customerId'] = customerId.toString();
    if (supplierId != null) queryParams['supplierId'] = supplierId.toString();
    if (warehouseId != null)
      queryParams['warehouseId'] = warehouseId.toString();

    final url = Uri.parse(
      '$base/api/reports/top-products',
    ).replace(queryParameters: queryParams);

    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('En değerli ürünler alınamadı: ${r.body}');
    }

    final decoded = jsonDecode(r.body);
    return (decoded as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> fetchPaymentMethods() async {
    final url = Uri.parse('$base/api/reports/filter-options/payment-methods');
    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Ödeme yöntemleri alınamadı');
    }

    final decoded = jsonDecode(r.body);
    return _asListOfMap(decoded);
  }

  static Future<List<Map<String, dynamic>>> fetchPaymentTypes() async {
    final url = Uri.parse('$base/api/reports/filter-options/payment-types');
    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Ödeme türleri alınamadı');
    }

    final decoded = jsonDecode(r.body);
    return _asListOfMap(decoded);
  }

  static Future<List<Map<String, dynamic>>> fetchReportCustomers() async {
    final url = Uri.parse('$base/api/reports/filter-options/customers');
    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Müşteriler alınamadı');
    }

    final decoded = jsonDecode(r.body);
    return _asListOfMap(decoded);
  }

  static Future<List<Map<String, dynamic>>> fetchReportSuppliers() async {
    final url = Uri.parse('$base/api/reports/filter-options/suppliers');
    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Tedarikçiler alınamadı');
    }

    final decoded = jsonDecode(r.body);
    return _asListOfMap(decoded);
  }

  static Future<List<Map<String, dynamic>>> fetchReportWarehouses() async {
    final url = Uri.parse('$base/api/reports/filter-options/warehouses');
    final r = await http.get(url).timeout(_t15);

    if (r.statusCode != 200) {
      throw Exception('Depolar alınamadı');
    }

    final decoded = jsonDecode(r.body);
    return _asListOfMap(decoded);
  }

  static Future<List<Map<String, dynamic>>> fetchReportCategories() async {
    final uri = Uri.parse('$base/api/reports/filter-options/categories');
    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode != 200) {
      throw Exception('Kategori seçenekleri alınamadı: ${response.body}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return List<Map<String, dynamic>>.from(decoded);
    }

    throw Exception('Beklenmeyen kategori seçenekleri cevabı: $decoded');
  }

  static Future<List<Map<String, dynamic>>> fetchSalesTrend({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? paymentMethod,
    int? customerId,
    int? supplierId,
    int? warehouseId,
    String period = 'monthly',
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null) {
      queryParams['startDate'] = startDate.toIso8601String();
    }
    if (endDate != null) {
      queryParams['endDate'] = endDate.toIso8601String();
    }
    if (category != null && category.trim().isNotEmpty) {
      queryParams['category'] = category;
    }
    if (paymentMethod != null && paymentMethod.trim().isNotEmpty) {
      queryParams['paymentMethod'] = paymentMethod;
    }
    if (customerId != null) {
      queryParams['customerId'] = customerId.toString();
    }
    if (supplierId != null) {
      queryParams['supplierId'] = supplierId.toString();
    }
    if (warehouseId != null) {
      queryParams['warehouseId'] = warehouseId.toString();
    }

    queryParams['period'] = period;

    final uri = Uri.parse(
      '$base/api/reports/sales-trend',
    ).replace(queryParameters: queryParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode != 200) {
      throw Exception('Satış trend verisi alınamadı: ${response.body}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return List<Map<String, dynamic>>.from(decoded);
    }

    throw Exception('Beklenmeyen sales-trend cevabı: $decoded');
  }

  static Future<List<Map<String, dynamic>>> fetchDeadStockByCategory({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? paymentMethod,
    int? customerId,
    int? supplierId,
    int? warehouseId,
    int deadStockDays = 90,
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null) {
      queryParams['startDate'] = startDate.toIso8601String();
    }
    if (endDate != null) {
      queryParams['endDate'] = endDate.toIso8601String();
    }
    if (category != null && category.trim().isNotEmpty) {
      queryParams['category'] = category;
    }
    if (paymentMethod != null && paymentMethod.trim().isNotEmpty) {
      queryParams['paymentMethod'] = paymentMethod;
    }
    if (customerId != null) {
      queryParams['customerId'] = customerId.toString();
    }
    if (supplierId != null) {
      queryParams['supplierId'] = supplierId.toString();
    }
    if (warehouseId != null) {
      queryParams['warehouseId'] = warehouseId.toString();
    }

    final uri = Uri.parse(
      '$base/api/reports/dead-stock-by-category',
    ).replace(queryParameters: queryParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode != 200) {
      throw Exception('Dead stock verisi alınamadı: ${response.body}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return List<Map<String, dynamic>>.from(decoded);
    }

    throw Exception('Beklenmeyen dead-stock-by-category cevabı: $decoded');
  }

  static Future<List<dynamic>> fetchWarehouseStock(
    Map<String, dynamic> filter,
  ) async {
    final cleanParams = <String, String>{};

    filter.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        cleanParams[key] = value.toString();
      }
    });

    final uri = Uri.parse(
      '$base/api/reports/warehouse-stock',
    ).replace(queryParameters: cleanParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode != 200) {
      throw Exception('Depo stok grafiği verisi alınamadı: ${response.body}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return decoded;
    }

    if (decoded is Map<String, dynamic>) {
      if (decoded['data'] is List) {
        return List<dynamic>.from(decoded['data']);
      }
      if (decoded['items'] is List) {
        return List<dynamic>.from(decoded['items']);
      }
    }

    throw Exception('Beklenmeyen warehouse-stock cevabı: $decoded');
  }

  static Future<List<dynamic>> fetchCategoryPerformance(
    Map<String, dynamic> filter,
  ) async {
    final cleanParams = <String, String>{};

    filter.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        cleanParams[key] = value.toString();
      }
    });

    final uri = Uri.parse(
      '$base/api/reports/category-performance',
    ).replace(queryParameters: cleanParams);

    final response = await http.get(uri).timeout(_t15);

    if (response.statusCode != 200) {
      throw Exception('Kategori performans verisi alınamadı: ${response.body}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return decoded;
    }

    if (decoded is Map<String, dynamic>) {
      if (decoded['data'] is List) {
        return List<dynamic>.from(decoded['data']);
      }
      if (decoded['items'] is List) {
        return List<dynamic>.from(decoded['items']);
      }
    }

    throw Exception('Beklenmeyen category-performance cevabı: $decoded');
  }
}
