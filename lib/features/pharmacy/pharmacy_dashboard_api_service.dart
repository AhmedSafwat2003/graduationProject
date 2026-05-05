import 'package:dio/dio.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_api_service.dart';

class PharmacyDashboardApiService {
  static const String _base = 'https://medix.runasp.net';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _base,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );

  static Future<Options> _auth({String ct = 'application/json'}) async {
    final token = await PharmacyApiService.getAccessToken();
    return Options(headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': ct,
    });
  }

  // ══════════════════════════════════════════════
  // GET /api/Pharmacy/profile
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getMyProfile() async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/profile',
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'فشل جلب بيانات الصيدلية'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // GET /api/Pharmacy/dashboard/{pharmacyId}
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getDashboard(String pharmacyId) async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/dashboard/$pharmacyId',
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'فشل جلب إحصائيات الداش بورد'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // GET /api/Pharmacy/{pharmacyId}
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getPharmacyById(String pharmacyId) async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/$pharmacyId',
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'فشل جلب بيانات الصيدلية'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // PUT /api/Pharmacy/update/{pharmacyId}
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> updatePharmacy({
    required String pharmacyId,
    String? name,
    String? address,
    String? phone,
    String? city,
    String? governorate,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (name != null && name.isNotEmpty) params['name'] = name;
      if (address != null && address.isNotEmpty) params['address'] = address;
      if (phone != null && phone.isNotEmpty) params['phone'] = phone;
      if (city != null && city.isNotEmpty) params['city'] = city;
      if (governorate != null && governorate.isNotEmpty) params['governorate'] = governorate;

      final response = await _dio.put(
        '/api/Pharmacy/update/$pharmacyId',
        queryParameters: params,
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تعديل بيانات الصيدلية بنجاح'};
      }
      return {'success': false, 'message': 'فشل تعديل بيانات الصيدلية'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // GET /api/Pharmacy/GetAllPharmacyInvetoryMedicine
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getAllInventory() async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/GetAllPharmacyInvetoryMedicine',
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? []};
      }
      return {'success': false, 'message': 'فشل جلب المخزون'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // POST /api/Pharmacy/product/add
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> addProduct({
    required String name,
    required String description,
    required String category,
  }) async {
    try {
      final response = await _dio.post(
        '/api/Pharmacy/product/add',
        data: {'name': name, 'description': description, 'category': category},
        options: await _auth(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'فشل إضافة المنتج'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // POST /api/Pharmacy/inventory/add
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> addToInventory({
    required String pharmacyProductId,
    required double price,
    required int quantity,
    required bool isAvailable,
  }) async {
    try {
      final response = await _dio.post(
        '/api/Pharmacy/inventory/add',
        data: {
          'pharmacyProductId': pharmacyProductId,
          'price': price,
          'quantity': quantity,
          'isAvailable': isAvailable,
        },
        options: await _auth(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'فشل إضافة المنتج للمخزون'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // PUT /api/Pharmacy/UpdateMedicine
  // Query: Invetoryid, price?, productName?, category?
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> updateMedicine({
    required String inventoryId,
    double? price,
    String? productName,
    String? category,
  }) async {
    try {
      final params = <String, dynamic>{'Invetoryid': inventoryId};
      if (price != null) params['price'] = price;
      if (productName != null && productName.isNotEmpty) params['productName'] = productName;
      if (category != null && category.isNotEmpty) params['category'] = category;

      final response = await _dio.put(
        '/api/Pharmacy/UpdateMedicine',
        queryParameters: params,
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تعديل الدواء بنجاح'};
      }
      return {'success': false, 'message': 'فشل تعديل الدواء'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // ✅ FIXED: PATCH /api/Pharmacy/UpdateStock
  // Query: Invetoryid + newQuantity (كلاهما query params — مفيش path)
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> updateStock({
    required String inventoryId,
    required int newQuantity,
  }) async {
    try {
      final response = await _dio.patch(
        '/api/Pharmacy/UpdateStock',
        queryParameters: {
          'Invetoryid': inventoryId,
          'newQuantity': newQuantity,
        },
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تحديث الكمية بنجاح'};
      }
      return {'success': false, 'message': 'فشل تحديث الكمية'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // DELETE /api/Pharmacy/DeleteMedicine
  // Query: Invetoryid
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> deleteMedicine(String inventoryId) async {
    try {
      final response = await _dio.delete(
        '/api/Pharmacy/DeleteMedicine',
        queryParameters: {'Invetoryid': inventoryId},
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم حذف الدواء بنجاح'};
      }
      return {'success': false, 'message': 'فشل حذف الدواء'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // GET /api/Pharmacy/SearchInSpecificPharmacy
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> searchInPharmacy({
    required String pharmacyId,
    required String query,
  }) async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/SearchInSpecificPharmacy',
        queryParameters: {
          'pharmacyId': pharmacyId,
          'DrugNameOrCategory': query,
        },
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? []};
      }
      return {'success': false, 'message': 'فشل البحث'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // ✅ NEW: GET /api/Pharmacy/GetPharmacyOrders
  // Response: [{ orderId, totalAmount, status, invoiceId, invoiceTotalAmount, paymentStatus }]
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getPharmacyOrders() async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/GetPharmacyOrders',
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? []};
      }
      return {'success': false, 'message': 'فشل جلب الطلبات'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ══════════════════════════════════════════════
  // ✅ NEW: GET /api/Pharmacy/pharmacy/GetPharmacyOrdersByStatus/filter
  // Query: status (Pending / Completed / Cancelled / ...)
  // ══════════════════════════════════════════════
  static Future<Map<String, dynamic>> getPharmacyOrdersByStatus(String status) async {
    try {
      final response = await _dio.get(
        '/api/Pharmacy/pharmacy/GetPharmacyOrdersByStatus/filter',
        queryParameters: {'status': status},
        options: await _auth(),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? []};
      }
      return {'success': false, 'message': 'فشل جلب الطلبات'};
    } on DioException catch (e) {
      return _err(e);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Map<String, dynamic> _err(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاتصال'};
    }
    if (e.response != null) {
      final d = e.response?.data;
      String msg = 'حدث خطأ (${e.response?.statusCode})';
      if (d is Map && d.containsKey('message')) {
        msg = d['message'];
      } else if (d is String && d.isNotEmpty) {
        msg = d;
      }
      return {
        'success': false,
        'message': msg,
        'statusCode': e.response?.statusCode,
      };
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
}