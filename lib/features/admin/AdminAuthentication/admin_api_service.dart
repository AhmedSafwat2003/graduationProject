// lib/features/admin/Admin Authentication/admin_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminApiService {
  static const String baseUrl = 'https://medix.runasp.net';

  static const String loginEndpoint        = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint       = '/api/Authentication/Logout';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl:        baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers:        {'Accept': 'application/json'},
    ),
  );

  static bool _isRefreshing = false;
  static final List<Completer<bool>> _pendingRequests = [];

  // ─────────────────────────────────────────────
  // INITIALIZE
  // ─────────────────────────────────────────────
  static void initialize() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final refreshed = await _refreshAccessToken();
          if (refreshed) {
            final opts = Options(
              method:  error.requestOptions.method,
              headers: Map.from(error.requestOptions.headers),
            );
            final token = await getAccessToken();
            opts.headers!['Authorization'] = 'Bearer $token';
            final response = await _dio.request(
              error.requestOptions.path,
              data:            error.requestOptions.data,
              queryParameters: error.requestOptions.queryParameters,
              options:         opts,
            );
            return handler.resolve(response);
          } else {
            await logout();
            return handler.reject(error);
          }
        }
        return handler.next(error);
      },
      onResponse: (response, handler) => handler.next(response),
    ));

    _dio.interceptors.add(LogInterceptor(
      requestBody:    true,
      responseBody:   true,
      error:          true,
      requestHeader:  true,
      responseHeader: false,
    ));
  }

  // ─────────────────────────────────────────────
  // JWT DECODER
  // ─────────────────────────────────────────────
  static Map<String, dynamic> _parseJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) throw Exception('Invalid token');
      final normalized = base64Url.normalize(parts[1]);
      return json.decode(utf8.decode(base64Url.decode(normalized)));
    } catch (e) {
      print('❌ JWT Parse Error: $e');
      return {};
    }
  }

  // ─────────────────────────────────────────────
  // 1. LOGIN — Admin only
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    List<String> allowedRoles = const ['admin'],
  }) async {
    try {
      print('🔵 Admin Login | email: $email');

      final response = await _dio.post(
        loginEndpoint,
        data: {'User.Email': email, 'User.Password': password},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers:     {'Accept': 'application/json'},
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data        = response.data;
        final accessToken = data['accessToken'];

        if (accessToken == null) {
          return {'success': false, 'message': 'فشل تسجيل الدخول - لم يتم إرجاع Token'};
        }

        final tokenData = _parseJwt(accessToken);
        String? role =
            tokenData['role'] ??
            tokenData['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
            tokenData['Role'];

        final normalizedRole = role?.toLowerCase() ?? '';
        final isAllowed =
            allowedRoles.map((r) => r.toLowerCase()).contains(normalizedRole);

        if (role != null && !isAllowed) {
          return {
            'success': false,
            'message': 'هذا الحساب مسجل كـ ($role). يرجى استخدام التطبيق المناسب.',
          };
        }

        await saveAccessToken(accessToken);
        if (data['refreshToken'] != null)
          await saveRefreshToken(data['refreshToken']);
        if (data['accessTokenExpiration'] != null)
          await _saveAccessTokenExpiration(data['accessTokenExpiration']);
        if (data['refreshTokenExpiration'] != null)
          await _saveRefreshTokenExpiration(data['refreshTokenExpiration']);
        await _saveUserType(role ?? 'unknown');

        return {
          'success': true,
          'data':    data,
          'role':    role,
          'message': data['message'] ?? 'تم تسجيل الدخول بنجاح',
        };
      }
      return {'success': false, 'message': 'فشل تسجيل الدخول'};
    } on DioException catch (e) {
      return _handleDioError(e);
    } on SocketException {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ غير متوقع: ${e.toString()}'};
    }
  }

  // ─────────────────────────────────────────────
  // 2. REFRESH TOKEN
  // ─────────────────────────────────────────────
  static Future<bool> _refreshAccessToken() async {
    if (_isRefreshing) return await _waitForRefresh();
    _isRefreshing = true;
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        _isRefreshing = false;
        return false;
      }
      final response = await _dio.post(
        refreshTokenEndpoint,
        data:    {'RefreshToken': refreshToken},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers:     {'Accept': 'application/json'},
        ),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data['accessToken']  != null) await saveAccessToken(data['accessToken']);
        if (data['refreshToken'] != null) await saveRefreshToken(data['refreshToken']);
        if (data['accessTokenExpiration'] != null)
          await _saveAccessTokenExpiration(data['accessTokenExpiration']);
        if (data['refreshTokenExpiration'] != null)
          await _saveRefreshTokenExpiration(data['refreshTokenExpiration']);
        _isRefreshing = false;
        _resolvePendingRequests();
        return true;
      }
      _isRefreshing = false;
      _rejectPendingRequests();
      return false;
    } catch (e) {
      _isRefreshing = false;
      _rejectPendingRequests();
      return false;
    }
  }

  static Future<bool> _waitForRefresh() async {
    final c = Completer<bool>();
    _pendingRequests.add(c);
    return c.future;
  }

  static void _resolvePendingRequests() {
    for (final c in _pendingRequests) c.complete(true);
    _pendingRequests.clear();
  }

  static void _rejectPendingRequests() {
    for (final c in _pendingRequests) c.complete(false);
    _pendingRequests.clear();
  }

  // ─────────────────────────────────────────────
  // 3. LOGOUT
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> logout() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _dio.post(
          logoutEndpoint,
          data:    {'refreshToken': refreshToken},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            headers:     {'Accept': 'application/json'},
          ),
        );
      }
    } catch (e) {
      print('⚠️ Admin Logout API Error: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_access_token');
    await prefs.remove('admin_refresh_token');
    await prefs.remove('admin_access_token_expiration');
    await prefs.remove('admin_refresh_token_expiration');
    await prefs.remove('admin_user_type');
    _dio.options.headers.remove('Authorization');
    return {'success': true, 'message': 'تم تسجيل الخروج بنجاح'};
  }

  // ─────────────────────────────────────────────
  // HELPER METHODS
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> getWithAuth(String endpoint) async {
    try {
      final response = await _dio.get(endpoint);
      if (response.statusCode == 200) return {'success': true, 'data': response.data};
      return {'success': false, 'message': 'حدث خطأ في جلب البيانات'};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401)
        return {'success': false, 'message': 'انتهت صلاحية الجلسة', 'requireLogin': true};
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ: ${e.toString()}'};
    }
  }

  static Future<Map<String, dynamic>> postWithAuth(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(endpoint, data: data);
      if (response.statusCode == 200 || response.statusCode == 201)
        return {'success': true, 'data': response.data};
      return {'success': false, 'message': 'حدث خطأ في العملية'};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401)
        return {'success': false, 'message': 'انتهت صلاحية الجلسة', 'requireLogin': true};
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ: ${e.toString()}'};
    }
  }

  static String _extractErrorMessage(dynamic data, int? statusCode) {
    if (data == null) return 'حدث خطأ (كود: $statusCode)';
    if (data is String && data.isNotEmpty) return data;
    if (data is Map) {
      for (final key in ['message', 'Message', 'title', 'Title', 'error', 'Error']) {
        if (data[key] != null && data[key].toString().isNotEmpty)
          return data[key].toString();
      }
      if (data['errors'] != null) {
        if (data['errors'] is List && (data['errors'] as List).isNotEmpty)
          return (data['errors'] as List).join('\n');
        if (data['errors'] is Map) {
          final msgs = <String>[];
          (data['errors'] as Map).forEach((k, v) {
            if (v is List) msgs.addAll(v.map((e) => e.toString()));
            else           msgs.add(v.toString());
          });
          if (msgs.isNotEmpty) return msgs.join('\n');
        }
        if (data['errors'] is String) return data['errors'];
      }
    }
    return 'حدث خطأ غير متوقع (كود: $statusCode)';
  }

  // ─────────────────────────────────────────────
  // TOKEN STORAGE — مفاتيح خاصة بالـ admin
  // ─────────────────────────────────────────────
  static Future<void> saveAccessToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('admin_access_token', token);

  static Future<void> saveRefreshToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('admin_refresh_token', token);

  static Future<void> _saveAccessTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('admin_access_token_expiration', t);

  static Future<void> _saveRefreshTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('admin_refresh_token_expiration', t);

  static Future<void> _saveUserType(String t) async =>
      (await SharedPreferences.getInstance()).setString('admin_user_type', t);

  static Future<String?> getAccessToken() async =>
      (await SharedPreferences.getInstance()).getString('admin_access_token');

  static Future<String?> getRefreshToken() async =>
      (await SharedPreferences.getInstance()).getString('admin_refresh_token');

  static Future<String?> getUserType() async =>
      (await SharedPreferences.getInstance()).getString('admin_user_type');

  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  // ─────────────────────────────────────────────
  // ERROR HANDLING
  // ─────────────────────────────────────────────
  static Map<String, dynamic> _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
        return {'success': false, 'message': 'انتهت مهلة الاتصال'};
      case DioExceptionType.receiveTimeout:
        return {'success': false, 'message': 'انتهت مهلة استقبال البيانات'};
      case DioExceptionType.connectionError:
        return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
      default:
        break;
    }
    if (e.response != null) {
      final msg = _extractErrorMessage(e.response?.data, e.response?.statusCode);
      return {
        'success':    false,
        'message':    msg,
        'statusCode': e.response?.statusCode,
      };
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
}