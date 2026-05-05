// lib/features/patient/BodyPatient/Nurse/services/booking_api_service.dart

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookingApiService {
  static const String _baseUrl = 'https://medix.runasp.net';

  static const String _tokenKey        = 'auth_token';
  static const String _patientTokenKey = 'patient_access_token';
  static const String _accessTokenKey  = 'access_token';
  static const String _nurseTokenKey   = 'nurse_access_token';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl:        _baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  // ══════════════════════════════════════════════════════
  // TOKEN HELPERS
  // ══════════════════════════════════════════════════════

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [_patientTokenKey, _nurseTokenKey, _tokenKey, _accessTokenKey]) {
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
      _tokenKey, _patientTokenKey, _accessTokenKey, _nurseTokenKey,
      'refresh_token', 'user_type', 'doctor_access_token',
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
      if (data.containsKey('bookingID') || data.containsKey('id')) return [data];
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
  static Future<List<dynamic>> getNursePendingBookings() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get('/api/Nurse/pending-bookings', options: _opts(token));
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 200) return _parseList(r.data);
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      throw Exception(_extractMsg(e.response?.data, e.response?.statusCode));
    }
  }

  /// GET /api/Nurse/Confirmed-bookings
  static Future<List<dynamic>> getNurseConfirmedBookings() async {
    final token = await _getNurseToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final r = await _dio.get('/api/Nurse/Confirmed-bookings', options: _opts(token));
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
      final r = await _dio.get('/api/Nurse/Completed-bookings', options: _opts(token));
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
  static Future<bool> updateBookingStatus(String bookingId, String request) async {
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

  // ══════════════════════════════════════════════════════
  // PATIENT ENDPOINTS
  // ══════════════════════════════════════════════════════

  /// POST /api/Patient/book-nurse?NurseId=...
  static Future<bool> bookNurse(String nurseId) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      print('📤 bookNurse nurseId=$nurseId');
      final r = await _dio.post(
        '/api/Patient/book-nurse',
        queryParameters: {'NurseId': nurseId},
        options: Options(
          headers: {'Authorization': 'Bearer $token', 'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      print('📥 bookNurse ${r.statusCode} | ${r.data}');
      if (r.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (r.statusCode == 403) throw Exception('يجب تسجيل الدخول كمريض');
      return r.statusCode == 200 || r.statusCode == 201;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw Exception('UNAUTHORIZED');
      if (e.response?.statusCode == 403) throw Exception('يجب تسجيل الدخول كمريض');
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
    String? governorate,
    String? gender,
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('NO_TOKEN');
    try {
      final params = <String, dynamic>{'page': page};
      if (name != null && name.isNotEmpty) params['Searching.Name'] = name;
      if (city != null && city.isNotEmpty) params['Searching.City'] = city;
      if (governorate != null && governorate.isNotEmpty)
        params['Searching.Governorate'] = governorate;
      if (gender != null && gender.isNotEmpty)
        params['Searching.Gender'] = gender;
      if (minPrice != null) params['Searching.MinPrice'] = minPrice;
      if (maxPrice != null) params['Searching.MaxPrice'] = maxPrice;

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