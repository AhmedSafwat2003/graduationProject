// lib/features/pharmacy/PharmacyAuthentication/pharmacy_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PharmacyApiService {
  static const String baseUrl = 'https://medix.runasp.net';

  static const String loginEndpoint                 = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint          = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint                = '/api/Authentication/Logout';
  static const String registerPharmacyEndpoint      = '/api/Registeration/RegisterPharmacy';
  static const String confirmationEmailTypeEndpoint = '/api/Registeration/ConfirmationEmailType';
  static const String verifyOtpEndpoint             = '/api/Registeration/VerifyOTP';
  static const String verifyEmailEndpoint           = '/api/Registeration/VerifyEmail';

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
  // 1. LOGIN
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    List<String> allowedRoles = const ['pharmacy'],
  }) async {
    try {
      print('🔵 Login | email: $email');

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
  // 2. REGISTER PHARMACY
  //    ✅ كل حقل نصي يتبعت كـ bytes بـ utf-8
  //       عشان يقبل الأسماء العربية
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> registerPharmacy({
    required String name,
    required String email,
    required String phoneNumber,
    required String address,
    required String city,
    required String governorate,
    required String gender,
    required String birthDate,
    required String pharmacyLicense,
    File?           profileImage,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      print('🔵 Register | name=$name | email=$email');

      // ✅ الدالة دي بتحول أي نص (عربي أو إنجليزي) لـ MultipartFile
      //    مع تحديد charset=utf-8 صريح في الـ Content-Type
      //    ده اللي بيخلي الـ backend يقرأ العربي صح
      MultipartFile utf8Field(String value) => MultipartFile.fromBytes(
            utf8.encode(value),
            contentType: MediaType('text', 'plain', {'charset': 'utf-8'}),
          );

      final formData = FormData();

      // ✅ كل الحقول النصية بتتبعت كـ utf8Field
      formData.files.addAll([
        MapEntry('PharmacyDTO.Name',            utf8Field(name)),
        MapEntry('PharmacyDTO.Email',           utf8Field(email)),
        MapEntry('PharmacyDTO.PhoneNumber',     utf8Field(phoneNumber)),
        MapEntry('PharmacyDTO.Address',         utf8Field(address)),
        MapEntry('PharmacyDTO.City',            utf8Field(city)),
        MapEntry('PharmacyDTO.Governorate',     utf8Field(governorate)),
        MapEntry('PharmacyDTO.Gender',          utf8Field(gender)),
        MapEntry('PharmacyDTO.BirthDate',       utf8Field(birthDate)),
        MapEntry('PharmacyDTO.PharmacyLicense', utf8Field(pharmacyLicense)),
        MapEntry('PharmacyDTO.Password',        utf8Field(password)),
        MapEntry('PharmacyDTO.ConfirmPassword', utf8Field(confirmPassword)),
      ]);

      if (profileImage != null) {
        final ext      = profileImage.path.split('.').last.toLowerCase();
        final mimeType = ext == 'png' ? 'png' : 'jpeg';
        formData.files.add(MapEntry(
          'PharmacyDTO.Img',
          await MultipartFile.fromFile(
            profileImage.path,
            filename:    profileImage.path.split('/').last,
            contentType: MediaType('image', mimeType),
          ),
        ));
      }

      final response = await _dio.post(
        registerPharmacyEndpoint,
        data: formData,
        options: Options(
          // ✅ لا تحدد Content-Type يدوياً — Dio يضعه مع الـ boundary تلقائياً
          headers:        {'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout:    const Duration(seconds: 60),
        ),
      );

      print('📥 Register Status : ${response.statusCode}');
      print('📥 Register Data   : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final raw = response.data;

        if (raw is Map) {
          // تحقق من فشل صريح في الـ response body
          final isSuccess = raw['iSucsses']    ??
                            raw['isSuucessed'] ??
                            raw['isSuccess']   ??
                            raw['success']     ??
                            raw['IsSuccess'];

          if (isSuccess == false) {
            final errors = raw['errors'] as List?;
            final msg    = (errors != null && errors.isNotEmpty)
                ? errors.join('\n')
                : raw['message'] ?? 'فشل إنشاء حساب الصيدلية';
            return {'success': false, 'message': msg};
          }

          // ✅ استخراج userId — يجرب كل الأسماء الممكنة في كل مستويات الـ response
          final userId = _deepExtractUserId(raw);
          print('🆔 userId extracted: $userId');

          return {
            'success': true,
            'data':    raw,
            'userId':  userId,
            'message': raw['message'] ?? 'تم تسجيل الصيدلية بنجاح',
          };
        }

        return {
          'success': true,
          'data':    raw,
          'message': 'تم تسجيل الصيدلية بنجاح',
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(response.data, response.statusCode),
      };
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ غير متوقع: ${e.toString()}'};
    }
  }

  // ✅ يبحث عن userId في كل أعماق الـ Map بشكل recursive
  static String? _deepExtractUserId(dynamic node) {
    if (node == null) return null;

    const idKeys = [
      'obj',
      'userId', 'UserId', 'user_id', 'UserID', 'userID',
      'id',     'Id',     'ID',
    ];

    if (node is Map) {
      // ابحث في المستوى الحالي أولاً
      for (final key in idKeys) {
        final val = node[key];
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      }
      // ثم ابحث recursively في كل القيم
      for (final val in node.values) {
        final found = _deepExtractUserId(val);
        if (found != null) return found;
      }
    }

    if (node is List) {
      for (final item in node) {
        final found = _deepExtractUserId(item);
        if (found != null) return found;
      }
    }

    return null;
  }

  // ─────────────────────────────────────────────
  // 3. SEND CONFIRMATION EMAIL TYPE
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> sendConfirmationEmailType({
    required String userId,
    required String type,
  }) async {
    try {
      print('🔵 sendConfirmationEmailType | userId=$userId | type=$type');

      final response = await _dio.post(
        confirmationEmailTypeEndpoint,
        queryParameters: {
          'TypeDTO.UserId': userId,
          'TypeDTO.Type':   type,
        },
        options: Options(
          headers:        {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ sendConfirmationEmailType status: ${response.statusCode}');
      print('✅ sendConfirmationEmailType data  : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data      = response.data;
        final isSuccess = (data is Map)
            ? (data['iSucsses'] ?? data['isSuccess'] ?? true)
            : true;
        final msg = (data is Map)
            ? (data['message'] ?? (isSuccess ? 'تم الإرسال بنجاح' : 'فشل الإرسال'))
            : 'تم الإرسال بنجاح';
        return {'success': isSuccess, 'message': msg, 'data': data};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(response.data, response.statusCode),
      };
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ─────────────────────────────────────────────
  // 4. VERIFY OTP
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> verifyOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      print('🔵 verifyOtp | userId=$userId | otp=$otp');

      final response = await _dio.post(
        verifyOtpEndpoint,
        queryParameters: {'UserId': userId, 'Otp': otp},
        options: Options(
          headers:        {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ verifyOtp status: ${response.statusCode}');
      print('✅ verifyOtp data  : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'تم التحقق بنجاح! مرحباً بك'};
      }

      final data = response.data;
      String msg = 'رمز غير صحيح';
      if (data is Map)                            msg = data['message'] ?? data['title'] ?? msg;
      else if (data is String && data.isNotEmpty) msg = data;
      return {'success': false, 'message': msg};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ─────────────────────────────────────────────
  // 5. VERIFY EMAIL VIA LINK
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> verifyEmail({
    required String userId,
    required String token,
  }) async {
    try {
      final response = await _dio.post(
        verifyEmailEndpoint,
        queryParameters: {'UserId': userId, 'Token': token},
        options: Options(
          headers:        {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'تم التحقق من الإيميل بنجاح'};
      }

      final data = response.data;
      String msg = 'فشل التحقق';
      if (data is Map) msg = data['message'] ?? data['title'] ?? msg;
      return {'success': false, 'message': msg};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ─────────────────────────────────────────────
  // 6. REFRESH TOKEN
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
  // 7. LOGOUT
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
      print('⚠️ Logout API Error: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pharmacy_access_token');
    await prefs.remove('pharmacy_refresh_token');
    await prefs.remove('pharmacy_access_token_expiration');
    await prefs.remove('pharmacy_refresh_token_expiration');
    await prefs.remove('pharmacy_user_type');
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
  // TOKEN STORAGE
  // ─────────────────────────────────────────────
  static Future<void> saveAccessToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('pharmacy_access_token', token);

  static Future<void> saveRefreshToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('pharmacy_refresh_token', token);

  static Future<void> _saveAccessTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('pharmacy_access_token_expiration', t);

  static Future<void> _saveRefreshTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('pharmacy_refresh_token_expiration', t);

  static Future<void> _saveUserType(String t) async =>
      (await SharedPreferences.getInstance()).setString('pharmacy_user_type', t);

  static Future<String?> getAccessToken() async =>
      (await SharedPreferences.getInstance()).getString('pharmacy_access_token');

  static Future<String?> getRefreshToken() async =>
      (await SharedPreferences.getInstance()).getString('pharmacy_refresh_token');

  static Future<String?> getUserType() async =>
      (await SharedPreferences.getInstance()).getString('pharmacy_user_type');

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
      if (e.response?.statusCode == 409) {
        return {
          'success':    false,
          'message':    msg.isNotEmpty
              ? msg
              : 'البريد الإلكتروني أو رقم الهاتف أو الترخيص مسجل بالفعل',
          'statusCode': 409,
        };
      }
      return {
        'success':    false,
        'message':    msg,
        'statusCode': e.response?.statusCode,
      };
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
}