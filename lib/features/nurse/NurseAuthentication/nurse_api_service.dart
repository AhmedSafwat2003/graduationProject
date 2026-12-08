// lib/features/nurse/NurseAuthentication/nurse_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================
/// API Service كامل للممرض/الممرضة مع JWT Authentication
/// ============================================

class NurseApiService {
  // ✅ Base URL الصحيح
  static const String baseUrl = 'https://medix.runasp.net';

  // ✅ Authentication Endpoints
  static const String loginEndpoint          = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint   = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint         = '/api/Authentication/Logout';

  // ✅ Registration Endpoints
  static const String registerNurseEndpoint  = '/api/Registeration/RegisterNurse';

  // ✅ Email Verification Endpoints
  static const String confirmationEmailTypeEndpoint =
      '/api/Registeration/ConfirmationEmailType';
  static const String verifyOtpEndpoint = '/api/Registeration/VerifyEmailOTP';
  static const String verifyEmailEndpoint =
      '/api/Registeration/VerifyEmail';
  // ضيفهم جنب باقي الـ Endpoints
static const String forgetPasswordOtpEndpoint = '/api/Authentication/ForgetPassswordViaOtp';
static const String resetPasswordOtpEndpoint  = '/api/Authentication/ResetPasswordByOtp';

/// إرسال OTP لإعادة تعيين كلمة السر
static Future<Map<String, dynamic>> forgetPasswordViaOtp({
  required String email,
}) async {
  try {
    final formData = FormData.fromMap({'Email': email});

    final response = await _dio.post(
      forgetPasswordOtpEndpoint,
      data: formData,
      options: Options(
        headers:        {'Accept': 'application/json'},
        validateStatus: (s) => s != null && s < 600,
      ),
    );

    final data = response.data;
    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data is Map && (data['iSucsses'] ?? data['isSuccess'] ?? false) == true) {
      return {'success': true, 'message': data['message'] ?? 'تم إرسال الرمز بنجاح'};
    }
    return {
      'success': false,
      'message': data is Map
          ? (data['message'] ?? 'فشل إرسال الرمز')
          : _extractErrorMessage(data, response.statusCode),
    };
  } on DioException catch (e) {
    return _handleDioError(e);
  } catch (e) {
    return {'success': false, 'message': 'حدث خطأ: ${e.toString()}'};
  }
}

/// إعادة تعيين كلمة السر باستخدام الـ OTP
static Future<Map<String, dynamic>> resetPasswordByOtp({
  required String email,
  required String otp,
  required String newPassword,
}) async {
  try {
    final formData = FormData.fromMap({
      'ResetDto.Email':       email,
      'ResetDto.Otp':         otp,
      'ResetDto.NewPassword': newPassword,
    });

    final response = await _dio.put(
      resetPasswordOtpEndpoint,
      data: formData,
      options: Options(
        headers:        {'Accept': 'application/json'},
        validateStatus: (s) => s != null && s < 600,
      ),
    );

    final data = response.data;
    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data is Map && (data['iSucsses'] ?? data['isSuccess'] ?? false) == true) {
      return {'success': true, 'message': data['message'] ?? 'تم تغيير كلمة السر بنجاح'};
    }
    return {
      'success': false,
      'message': data is Map
          ? (data['message'] ?? 'فشل تغيير كلمة السر')
          : _extractErrorMessage(data, response.statusCode),
    };
  } on DioException catch (e) {
    return _handleDioError(e);
  } catch (e) {
    return {'success': false, 'message': 'حدث خطأ: ${e.toString()}'};
  }
}
  // Dio instance
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl:        baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );

  // Flag لمنع Multiple Refresh Requests
  static bool _isRefreshing = false;
  static final List<Completer<bool>> _pendingRequests = [];

  /// ============================================
  /// تهيئة الـ Dio مع Interceptors
  /// ============================================
  static void initialize() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            print('🔴 401 Error - Access Token Expired');
            final refreshed = await _refreshAccessToken();
            if (refreshed) {
              print('✅ Token Refreshed - Retrying Request');
              final opts = Options(
                method:  error.requestOptions.method,
                headers: error.requestOptions.headers,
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
              print('❌ Token Refresh Failed - Logging Out');
              await logout();
              return handler.reject(error);
            }
          }
          return handler.next(error);
        },
        onResponse: (response, handler) => handler.next(response),
      ),
    );

    _dio.interceptors.add(LogInterceptor(
      requestBody:    true,
      responseBody:   true,
      error:          true,
      requestHeader:  true,
      responseHeader: false,
    ));
  }

  /// ============================================
  /// JWT Token Decoder
  /// ============================================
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

  /// ============================================
  /// 1. Login
  /// ============================================
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    List<String> allowedRoles = const ['nurse'],
  }) async {
    try {
      print('🔵 محاولة تسجيل الدخول... Email: $email');

      final response = await _dio.post(
        loginEndpoint,
        data: {'User.Email': email, 'User.Password': password},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers:     {'Accept': 'application/json'},
        ),
      );

      print('✅ Login Response Status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data         = response.data;
        final accessToken  = data['accessToken'];

        if (accessToken == null) {
          return {'success': false, 'message': 'فشل تسجيل الدخول - لم يتم إرجاع Token'};
        }

        final tokenData = _parseJwt(accessToken);
        String? role = tokenData['role'] ??
            tokenData['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
            tokenData['Role'];

        print('👤 User Role: $role');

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
        if (data['refreshToken'] != null)        await saveRefreshToken(data['refreshToken']);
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

  /// ============================================
  /// 2. Register Nurse
  /// ============================================
 static Future<Map<String, dynamic>> registerNurse({
  required String fName,
  required String mName,
  required String lName,
  required String ssn,
  required String userName,
  required String email,
  required String gender,          // ✅ بقت String: 'male' / 'female'
  File?           profileImage,
  required String birthDate,       // ✅ صيغة d-M-yyyy زي مثال الـ API: 12-1-2004
  required String governorate,     // ✅ بقت String: مثلاً 'KafrElSheikh'
  required String city,
  required String addressInDetails,
  required String phone,
  required String experence,
  required String degree,
  File?           certificationImage,
  File?           credentialsImage,
  required double pricePerHours,   // ✅ اتغير اسمه من pricePerDay
  required String password,
  required String confirmPassword,
  String?         workAt,          // ✅ اختياري
  required String nurseSpecialty,  // ✅ جديد ومطلوب
}) async {
  try {
    print('🔵 محاولة تسجيل ممرض/ممرضة جديد...');

    final formData = FormData.fromMap({
      'NurseDTO.FName':           fName,
      'NurseDTO.MName':           mName,
      'NurseDTO.LName':           lName,
      'NurseDTO.SSN':             ssn,
      'NurseDTO.UserName':        userName,
      'NurseDTO.Email':           email,
      'NurseDTO.Gender':          gender,
      'NurseDTO.BirthDate':       birthDate,
      'NurseDTO.Governorate':     governorate,
      'NurseDTO.City':            city,
      'NurseDTO.AddressInDetails':addressInDetails,
      'NurseDTO.Phone':           phone,
      'NurseDTO.Experence':       experence,
      'NurseDTO.Degree':          degree,
      'NurseDTO.PricePerHours':   pricePerHours,
      'NurseDTO.Password':        password,
      'NurseDTO.ConfirmPassword': confirmPassword,
      'NurseDTO.NurseSpecialty':  nurseSpecialty,
      if (workAt != null && workAt.isNotEmpty) 'NurseDTO.WorkAt': workAt,
    });

    if (profileImage != null) {
      formData.files.add(MapEntry(
        'NurseDTO.Img',
        await MultipartFile.fromFile(profileImage.path,
            filename: profileImage.path.split('/').last),
      ));
    }
    if (certificationImage != null) {
      formData.files.add(MapEntry(
        'NurseDTO.CertificationImg',
        await MultipartFile.fromFile(certificationImage.path,
            filename: certificationImage.path.split('/').last),
      ));
    }
    if (credentialsImage != null) {
      formData.files.add(MapEntry(
        'NurseDTO.CrediateImg',
        await MultipartFile.fromFile(credentialsImage.path,
            filename: credentialsImage.path.split('/').last),
      ));
    }

    final response = await _dio.post(
      registerNurseEndpoint,
      data: formData,
      options: Options(
        headers:        {'Accept': '*/*'},
        validateStatus: (s) => s != null && s < 600,
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout:    const Duration(seconds: 60),
      ),
    );

    print('📥 Register Status: ${response.statusCode}');
    print('📥 Register Data:   ${response.data}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final responseData = response.data;
      if (responseData is Map) {
        final isSuccess = responseData['iSucsses'] ??
            responseData['isSuccess'] ??
            responseData['success'] ??
            responseData['IsSuccess'];
        if (isSuccess == false) {
          return {
            'success': false,
            'message': _extractErrorMessage(responseData, response.statusCode),
          };
        }
      }
      return {
  'success': true,
  'data': response.data['data'], // ✅ يرجع الـ UserId فقط
  'message': response.data['message'] ?? 'تم إنشاء حساب الممرض/الممرضة بنجاح',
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

  /// ============================================
  /// 3. Send Confirmation Email Type (OTP or Link)
  /// ============================================
  static Future<Map<String, dynamic>> sendConfirmationEmailType({
    required String userId,
    required String type,
  }) async {
    try {
      print('🔵 [Nurse] إرسال طريقة التحقق: $type | userId: $userId');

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

      print('✅ Status: ${response.statusCode}');
      print('✅ Data:   ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map) {
          final isSuccess = data['iSucsses'] ?? data['isSuccess'] ?? true;
          return {
            'success': isSuccess,
            'message': data['message'] ??
                (isSuccess ? 'تم الإرسال بنجاح' : 'فشل الإرسال'),
            'data': data,
          };
        }
        return {'success': true, 'message': 'تم الإرسال بنجاح'};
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

  /// ============================================
  /// 4. Verify OTP
  /// ============================================
static Future<Map<String, dynamic>> verifyOtp({
  required String userId,
  required String otp,
}) async {
  try {
    print('🔵 [Nurse] التحقق بالـ OTP | userId: $userId | otp: $otp');

    final response = await _dio.post(
      verifyOtpEndpoint,
      queryParameters: {
        'UserId': userId,
        'Otp': otp,
      },
      options: Options(
        headers: {'Accept': 'application/json'},
        validateStatus: (s) => s != null && s < 600,
      ),
    );

    print('✅ Verify OTP Status: ${response.statusCode}');
    print('✅ Verify OTP Data:   ${response.data}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      if (data is Map) {
        final isSuccess = data['iSucsses'] ?? data['isSuccess'] ?? true;
        if (isSuccess == false) {
          return {
            'success': false,
            'message': data['message'] ?? 'رمز غير صحيح',
          };
        }
        return {
          'success': true,
          'message': data['message'] ?? 'تم التحقق بنجاح! مرحباً بك',
        };
      }
      return {'success': true, 'message': 'تم التحقق بنجاح! مرحباً بك'};
    }

    final data = response.data;
    String msg = 'رمز غير صحيح';
    if (data is Map) {
      msg = data['message'] ?? data['title'] ?? msg;
    } else if (data is String && data.isNotEmpty) {
      msg = data;
    }
    return {'success': false, 'message': msg};
  } on DioException catch (e) {
    return _handleDioError(e);
  } catch (e) {
    return {'success': false, 'message': 'خطأ: ${e.toString()}'};
  }
} 

  /// ============================================
  /// 5. Verify Email via Link
  /// ============================================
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

  /// ============================================
  /// 6. Refresh Access Token
  /// ============================================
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
        data: {'refreshToken': refreshToken},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers:     {'Accept': 'application/json'},
        ),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data['accessToken']  != null) await saveAccessToken(data['accessToken']);
        if (data['refreshToken'] != null) await saveRefreshToken(data['refreshToken']);
        if (data['accessTokenExpiration']  != null)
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
    for (var c in _pendingRequests) c.complete(true);
    _pendingRequests.clear();
  }

  static void _rejectPendingRequests() {
    for (var c in _pendingRequests) c.complete(false);
    _pendingRequests.clear();
  }

  /// ============================================
  /// 7. Logout
  /// ============================================
  static Future<Map<String, dynamic>> logout() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _dio.post(
          logoutEndpoint,
          data: {'refreshToken': refreshToken},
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
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('access_token_expiration');
    await prefs.remove('refresh_token_expiration');
    await prefs.remove('user_type');
    _dio.options.headers.remove('Authorization');
    return {'success': true, 'message': 'تم تسجيل الخروج بنجاح'};
  }

  /// ============================================
  /// HELPER METHODS
  /// ============================================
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

  static Future<Map<String, dynamic>> putWithAuth(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put(endpoint, data: data);
      if (response.statusCode == 200) return {'success': true, 'data': response.data};
      return {'success': false, 'message': 'حدث خطأ في التحديث'};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401)
        return {'success': false, 'message': 'انتهت صلاحية الجلسة', 'requireLogin': true};
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ: ${e.toString()}'};
    }
  }

  // ── استخراج رسالة الخطأ ─────────────────────────────────
  static String _extractErrorMessage(dynamic data, int? statusCode) {
    if (data == null) return 'حدث خطأ (كود: $statusCode)';
    if (data is String && data.isNotEmpty) return data;
    if (data is Map) {
      for (final key in ['message', 'Message', 'title', 'Title', 'error', 'Error']) {
        if (data[key] != null && data[key].toString().isNotEmpty)
          return data[key].toString();
      }
      if (data['errors'] != null) {
        if (data['errors'] is Map) {
          final msgs = <String>[];
          (data['errors'] as Map).forEach((k, v) {
            if (v is List) msgs.addAll(v.map((e) => e.toString()));
            else msgs.add(v.toString());
          });
          if (msgs.isNotEmpty) return msgs.join('\n');
        } else if (data['errors'] is List) {
          return (data['errors'] as List).join('\n');
        } else if (data['errors'] is String) {
          return data['errors'];
        }
      }
    }
    return 'حدث خطأ غير متوقع (كود: $statusCode)';
  }

  /// ============================================
  /// TOKEN MANAGEMENT
  /// ============================================
  static Future<void> saveAccessToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('access_token', token);

  static Future<void> saveRefreshToken(String token) async =>
      (await SharedPreferences.getInstance()).setString('refresh_token', token);

  static Future<void> _saveAccessTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance()).setString('access_token_expiration', t);

  static Future<void> _saveRefreshTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance()).setString('refresh_token_expiration', t);

  static Future<void> _saveUserType(String t) async =>
      (await SharedPreferences.getInstance()).setString('user_type', t);

  static Future<String?> getAccessToken() async =>
      (await SharedPreferences.getInstance()).getString('access_token');

  static Future<String?> getRefreshToken() async =>
      (await SharedPreferences.getInstance()).getString('refresh_token');

  static Future<String?> getUserType() async =>
      (await SharedPreferences.getInstance()).getString('user_type');

  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  /// ============================================
  /// ERROR HANDLING
  /// ============================================
  static Map<String, dynamic> _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاتصال'};
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return {'success': false, 'message': 'انتهت مهلة استقبال البيانات'};
    }
    if (e.type == DioExceptionType.connectionError) {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    }
    if (e.response != null) {
      final msg = _extractErrorMessage(e.response?.data, e.response?.statusCode);
      if (e.response?.statusCode == 409) {
        return {
          'success': false,
          'message': msg.isNotEmpty
              ? msg
              : 'البريد الإلكتروني أو اسم المستخدم أو الرقم القومي مسجل بالفعل',
          'statusCode': 409,
        };
      }
      return {'success': false, 'message': msg, 'statusCode': e.response?.statusCode};
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
// ─── Remember Me ───────────────────────────────────────
static const String _keyRememberMe    = 'nurse_remember_me';
static const String _keySavedEmail    = 'nurse_saved_email';
static const String _keySavedPassword = 'nurse_saved_password';

static Future<void> saveCredentials({
  required String email,
  required String password,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_keyRememberMe, true);
  await prefs.setString(_keySavedEmail, email);
  await prefs.setString(_keySavedPassword, password);
}

static Future<void> clearCredentials() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_keyRememberMe);
  await prefs.remove(_keySavedEmail);
  await prefs.remove(_keySavedPassword);
}

static Future<Map<String, String?>> getSavedCredentials() async {
  final prefs = await SharedPreferences.getInstance();
  final rememberMe = prefs.getBool(_keyRememberMe) ?? false;
  if (!rememberMe) return {'email': null, 'password': null};
  return {
    'email':    prefs.getString(_keySavedEmail),
    'password': prefs.getString(_keySavedPassword),
  };
}

}
//دي خاصة بصفحة اللوجن والريجستر 