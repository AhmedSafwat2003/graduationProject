// lib/features/patient/BodyPatient/Nurse/services/booking_api_service.dart

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookingApiService {
  static const String _baseUrl = 'https://medix.runasp.net';

  static const String _tokenKey = 'auth_token';
  static const String _patientTokenKey = 'patient_access_token';
  static const String _accessTokenKey = 'access_token';
  static const String _nurseTokenKey = 'nurse_access_token';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  // ══════════════════════════════════════════════════════
  // TOKEN HELPERS
  // ══════════════════════════════════════════════════════

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      _patientTokenKey,
      _nurseTokenKey,
      _tokenKey,
      _accessTokenKey,
    ]) {
      final t = prefs.getString(k);
      if (t != null && t.isNotEmpty) return t;
    }
    return null;
  }

  static Future<String?> _getNurseToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [_nurseTokenKey, _tokenKey, _accessTokenKey]) {
      final t = prefs.getString(k);
      if (t != null && t.isNotEmpty) return t;
    }
    return null;
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      _tokenKey,
      _patientTokenKey,
      _accessTokenKey,
      _nurseTokenKey,
      'refresh_token',
      'user_type',
      'doctor_access_token',
    ]) {
      await prefs.remove(k);
    }
  }

  // ── Helpers ───────────────────────────────────────────
  static List<dynamic> _parseList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map) {
      final inner = data['data'] ?? data['items'] ?? data['bookings'];
      if (inner is List) return inner;
      if (data.containsKey('bookingID') || data.containsKey('id')) {
        return [data];
      }
    }
    return [];
  }

  static String _extractMsg(dynamic data, int? status) {
    if (data == null) return 'حدث خطأ (كود: $status)';
    if (data is String && data.isNotEmpty) return data;
    if (data is Map) {
      final msg = data['message'] ?? data['Message'] ?? data['title'];
      if (msg != null) return msg.toString();
    }
    return 'حدث خطأ (كود: $status)';
  }

  static Options _opts(String token) => Options(
    headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
    validateStatus: (s) => s != null && s < 600,
  );

  // ══════════════════════════════════════════════════════
  // NURSE ENDPOINTS
  // ══════════════════════════════════════════════════════

  /// GET /api/Nurse/profile
  static Future<Map<String, dynamic>?> getNurseProfile() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get('/api/Nurse/profile', options: _opts(token));
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map<String, dynamic>) {
        return r.data as Map<String, dynamic>;
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/pending-bookings
 /// GET /api/Patient/Profile
  static Future<Map<String, dynamic>?> getPatientProfile() async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Patient/Profile',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map<String, dynamic>) {
        return r.data as Map<String, dynamic>;
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// GET /api/Nurse/Confirmed-bookings
  static Future<List<dynamic>> getNurseConfirmedBookings() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/Confirmed-bookings',
        options: _opts(token),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200) return _parseList(r.data);
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/Completed-bookings
  static Future<List<dynamic>> getNurseCompletedBookings() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/Completed-bookings',
        options: _opts(token),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200) return _parseList(r.data);
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// PUT /api/Nurse/UpdateBookingStatus
  /// bookingId → query | request → multipart/form-data
  static Future<bool> updateBookingStatus(
    String bookingId,
    String request,
  ) async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      print('📤 UpdateBookingStatus id=$bookingId request=$request');
      final r = await _dio.put(
        '/api/Nurse/UpdateBookingStatus',
        queryParameters: {'bookingId': bookingId},
        data: FormData.fromMap({'request': request}),
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      print('📥 UpdateBookingStatus ${r.statusCode} | ${r.data}');
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      return r.statusCode == 200 || r.statusCode == 201;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// PUT /api/Nurse/booking-complete/{bookingId}
  static Future<bool> completeBooking(String bookingId) async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      print('📤 completeBooking id=$bookingId');
      final r = await _dio.put(
        '/api/Nurse/booking-complete/$bookingId',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      print('📥 completeBooking ${r.statusCode} | ${r.data}');
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      return r.statusCode == 200 || r.statusCode == 201;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// PUT /api/Nurse/EditPrice?NewPrice=...
  static Future<bool> editPrice(double newPrice) async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.put(
        '/api/Nurse/EditPrice',
        queryParameters: {'NewPrice': newPrice},
        options: _opts(token),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      return r.statusCode == 200 || r.statusCode == 201;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/GetAllServices → كل الخدمات المتاحة في النظام (id, name, description)
  static Future<List<Map<String, dynamic>>> getAllServices() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/GetAllServices',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is List) {
        return (r.data as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/GetAllServicesForNurse → الخدمات اللي الممرض/ة مضيفها بالفعل
  static Future<List<Map<String, dynamic>>> getNurseServices() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/GetAllServicesForNurse',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map) {
        final obj = (r.data as Map)['obj'];
        if (obj is List) {
          return obj
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/AddServicesForNurse?ServicesIds=...&ServicesIds=...
  static Future<bool> addServicesForNurse(List<String> serviceIds) async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/AddServicesForNurse',
        queryParameters: {'ServicesIds': serviceIds},
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map) {
        return (r.data as Map)['iSucsses'] == true;
      }
      return r.statusCode == 200;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/RemoveServicesForNurse?ServicesId=...
  static Future<bool> removeServiceForNurse(String serviceId) async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Nurse/RemoveServicesForNurse',
        queryParameters: {'ServicesId': serviceId},
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map) {
        return (r.data as Map)['iSucsses'] == true;
      }
      return r.statusCode == 200;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  // ══════════════════════════════════════════════════════
  // PATIENT ENDPOINTS
  // ══════════════════════════════════════════════════════

  /// POST /api/Patient/book-nurse?NurseId=...&Longitude=...&Latitude=...
  ///
  /// FIX: كان فيه تعريف مكرر لنفس البراميتر (positional + named) وده خطأ
  /// كومبايل. دلوقتي `nurseId` بقى باراميتر positional واحد بس،
  /// والباقي optional/named زي ما هو.
  static Future<Map<String, dynamic>> bookNurse(
    String nurseId, {
    double longitude = 0,
    double latitude = 0,
    String? bookDetails,
    String? addressNote,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final params = <String, dynamic>{
        'NurseId': nurseId,
        'Longitude': longitude,
        'Latitude': latitude,
      };
      if (bookDetails != null && bookDetails.isNotEmpty) {
        params['bookDetails'] = bookDetails;
      }
      if (addressNote != null && addressNote.isNotEmpty) {
        params['AddressNote'] = addressNote;
      }

      print('📤 bookNurse $params');
      final r = await _dio.post(
        '/api/Patient/book-nurse',
        queryParameters: params,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      print('📥 bookNurse ${r.statusCode} | ${r.data}');

      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 403) throw Exception('يجب تسجيل الدخول كمريض');

      final ok = r.statusCode == 200 || r.statusCode == 201;
      String message = ok ? 'تم إرسال طلب الحجز بنجاح' : 'فشل إنشاء الحجز';
      if (r.data is Map && (r.data as Map)['message'] != null) {
        message = (r.data as Map)['message'].toString();
      } else if (r.data is String && (r.data as String).isNotEmpty) {
        message = r.data as String;
      }
      return {'success': ok, 'message': message};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (e.response?.statusCode == 403) {
        throw Exception('يجب تسجيل الدخول كمريض');
      }
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// GET /api/Patient/GetAllServices
  static Future<List<Map<String, dynamic>>> getAllServicesPatient() async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Patient/GetAllServices',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is List) {
        return (r.data as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// GET /api/Patient/GetNurseDetailsById
  static Future<Map<String, dynamic>?> getNurseDetailsById(
    String nurseId,
  ) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Patient/GetNurseDetailsById',
        queryParameters: {'NurseID': nurseId},
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200 && r.data is Map<String, dynamic>) {
        return r.data as Map<String, dynamic>;
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// POST /api/Patient/MakingRate?TargetId=...&Rateing=One..Five  (form-data: Comment optional)
  static Future<Map<String, dynamic>> makingRate({
    required String targetId,
    required String rating, // 'One','Two','Three','Four','Five'
    String? comment,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.post(
        '/api/Patient/MakingRate',
        queryParameters: {'TargetId': targetId, 'Rateing': rating},
        data: FormData.fromMap({'Comment': comment ?? ''}),
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      final ok = r.statusCode == 200 || r.statusCode == 201;
      String message = ok ? 'تم إرسال التقييم بنجاح' : 'فشل إرسال التقييم';
      if (r.data is String && (r.data as String).isNotEmpty) {
        message = r.data as String;
      }
      return {'success': ok, 'message': message};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// POST /api/Patient/MakingComment?TargetId=...  (form-data: Comment)
  static Future<Map<String, dynamic>> makingComment({
    required String targetId,
    required String comment,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.post(
        '/api/Patient/MakingComment',
        queryParameters: {'TargetId': targetId},
        data: FormData.fromMap({'Comment': comment}),
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      final ok = r.statusCode == 200 || r.statusCode == 201;
      String message = ok ? 'تم إرسال التعليق بنجاح' : 'فشل إرسال التعليق';
      if (r.data is String && (r.data as String).isNotEmpty) {
        message = r.data as String;
      }
      return {'success': ok, 'message': message};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// GET /api/Patient/Get-patient-bookings-Nurse
  static Future<List<dynamic>> getPatientBookings() async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get(
        '/api/Patient/Get-patient-bookings-Nurse',
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200) return _parseList(r.data);
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  /// GET /api/Patient/GetNurseBySearch
  static Future<List<dynamic>> searchNurses({
    String? name,
    String? city,
    String? serviceId,
    String? governorate,
    String? rate, // One..Five
    String? gender,
    double? minPrice,
    double? maxPrice,
    String? specialty,
    int page = 1,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final params = <String, dynamic>{'page': page};
      if (name != null && name.isNotEmpty) params['Searching.Name'] = name;
      if (city != null && city.isNotEmpty) params['Searching.City'] = city;
      if (serviceId != null && serviceId.isNotEmpty) {
        params['Searching.ServiceID'] = serviceId;
      }
      if (governorate != null && governorate.isNotEmpty) {
        params['Searching.Governorate'] = governorate;
      }
      if (rate != null && rate.isNotEmpty) params['Searching.Rate'] = rate;
      if (gender != null && gender.isNotEmpty) {
        params['Searching.Gender'] = gender;
      }
      if (minPrice != null) params['Searching.MinPrice'] = minPrice;
      if (maxPrice != null) params['Searching.MaxPrice'] = maxPrice;
      if (specialty != null && specialty.isNotEmpty) {
        params['Searching.nurseSpecialty'] = specialty;
      }

      final r = await _dio.get(
        '/api/Patient/GetNurseBySearch',
        queryParameters: params,
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200) return _parseList(r.data);
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    } on SocketException {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }
}