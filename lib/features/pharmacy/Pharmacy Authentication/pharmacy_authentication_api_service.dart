// lib/features/pharmacy/PharmacyAuthentication/pharmacy_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PharmacyAuthenticationApiService {
  static const String baseUrl = 'https://medix.runasp.net';

  static const String loginEndpoint                 = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint          = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint                = '/api/Authentication/Logout';
  static const String registerPharmacyEndpoint      = '/api/Registeration/RegisterPharmacy';
  static const String confirmationEmailTypeEndpoint = '/api/Registeration/ConfirmationEmailType';
  static const String verifyOtpEndpoint             = '/api/Registeration/VerifyEmailOTP';
  static const String verifyEmailEndpoint           = '/api/Registeration/VerifyEmail';

  // ✅ Forget Password endpoints
  static const String forgetPasswordEndpoint        = '/api/Authentication/ForgetPassswordViaOtp';
  static const String resetPasswordEndpoint         = '/api/Authentication/ResetPasswordByOtp';

  // ✅ SharedPreferences keys for Remember Me
  static const String _keyRememberMe    = 'pharmacy_remember_me';
  static const String _keySavedEmail    = 'pharmacy_saved_email';
  static const String _keySavedPassword = 'pharmacy_saved_password';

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
  // REMEMBER ME - Save / Load / Clear
  // ─────────────────────────────────────────────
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

  static Future<bool> isRememberMeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRememberMe) ?? false;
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
    double?         latitude,
    double?         longitude,
  }) async {
    try {
      print('🔵 Register | name=$name | email=$email | lat=$latitude | lng=$longitude');

      MultipartFile utf8Field(String value) => MultipartFile.fromBytes(
            utf8.encode(value),
            contentType: MediaType('text', 'plain', {'charset': 'utf-8'}),
          );

      final formData = FormData();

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

      if (latitude != null) {
        formData.fields.add(MapEntry('PharmacyDTO.Latitude', latitude.toString()));
      }
      if (longitude != null) {
        formData.fields.add(MapEntry('PharmacyDTO.Longitude', longitude.toString()));
      }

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
          headers:        {'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout:    const Duration(seconds: 60),
        ),
      );

      print('📥 Register Status : ${response.statusCode}');
      print('📥 Register Data   : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final raw    = response.data;
        String? userId = _deepExtractUserId(raw);

        if (userId != null && userId.isNotEmpty) {
          return {
            'success': true,
            'data':    raw,
            'userId':  userId,
            'message': raw['message'] ?? 'تم تسجيل الصيدلية بنجاح',
          };
        }

        final isSuccess = raw['iSucsses']    ??
                          raw['isSuucessed'] ??
                          raw['isSuccess']   ??
                          raw['success']     ??
                          raw['IsSuccess'];

        if (isSuccess == true) {
          return {
            'success': true,
            'data':    raw,
            'userId':  userId,
            'message': raw['message'] ?? 'تم تسجيل الصيدلية بنجاح',
          };
        }

        if (raw is Map && raw.isNotEmpty) {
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

  static String? _deepExtractUserId(dynamic node) {
    if (node == null) return null;

    const idKeys = [
      'data', 'obj',
      'userId', 'UserId', 'user_id', 'UserID', 'userID',
      'id',    'Id',     'ID',
    ];

    if (node is Map) {
      for (final key in idKeys) {
        final val = node[key];
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      }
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

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data      = response.data;
        final isSuccess = (data is Map)
            ? (data['iSucsses'] ?? data['isSuccess'] ?? true)
            : true;
        final msg = (data is Map)
            ? (data['message'] ?? (isSuccess ? 'تم الإرسال بنجاح' : 'فشل الإرسال'))
            : 'تم الإرسال بنجاح';
        return {'success': true, 'message': msg, 'data': data};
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
  // 4. VERIFY OTP (Registration)
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> verifyOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      final response = await _dio.post(
        verifyOtpEndpoint,
        queryParameters: {'UserId': userId, 'Otp': otp},
        options: Options(
          headers:        {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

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
  // 6. FORGET PASSWORD - Send OTP to Email
  // POST /api/Authentication/ForgetPassswordViaOtp
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> forgetPasswordSendOtp({
    required String email,
  }) async {
    try {
      print('🔵 ForgetPassword | email: $email');

      final formData = FormData.fromMap({'Email': email});

      final response = await _dio.post(
        forgetPasswordEndpoint,
        data: formData,
        options: Options(
          headers:        {'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('📥 ForgetPassword Status: ${response.statusCode}');
      print('📥 ForgetPassword Data  : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data      = response.data;
        final isSuccess = (data is Map)
            ? (data['iSucsses'] ?? data['isSuccess'] ?? true)
            : true;

        if (isSuccess == true || isSuccess == null) {
          final msg = (data is Map)
              ? (data['message'] ?? 'تم إرسال كود التحقق إلى بريدك الإلكتروني')
              : 'تم إرسال كود التحقق إلى بريدك الإلكتروني';
          return {'success': true, 'message': msg};
        }

        final errMsg = (data is Map)
            ? (data['message'] ?? 'البريد الإلكتروني غير مسجل')
            : 'البريد الإلكتروني غير مسجل';
        return {'success': false, 'message': errMsg};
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
  // 7. RESET PASSWORD BY OTP
  // PUT /api/Authentication/ResetPasswordByOtp
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> resetPasswordByOtp({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      print('🔵 ResetPassword | email: $email | otp: $otp');

      final formData = FormData.fromMap({
        'ResetDto.Email':       email,
        'ResetDto.Otp':         otp,
        'ResetDto.NewPassword': newPassword,
      });

      final response = await _dio.put(
        resetPasswordEndpoint,
        data: formData,
        options: Options(
          headers:        {'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('📥 ResetPassword Status: ${response.statusCode}');
      print('📥 ResetPassword Data  : ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data      = response.data;
        final isSuccess = (data is Map)
            ? (data['iSucsses'] ?? data['isSuccess'] ?? true)
            : true;

        if (isSuccess == true || isSuccess == null) {
          final msg = (data is Map)
              ? (data['message'] ?? 'تم تغيير كلمة السر بنجاح')
              : 'تم تغيير كلمة السر بنجاح';
          return {'success': true, 'message': msg};
        }

        final errMsg = (data is Map)
            ? (data['message'] ?? 'رمز التحقق غير صحيح أو منتهي الصلاحية')
            : 'رمز التحقق غير صحيح أو منتهي الصلاحية';
        return {'success': false, 'message': errMsg};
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
  // 8. REFRESH TOKEN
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
  // 9. LOGOUT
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
  // PHARMACY LOCATION STORAGE
  // ─────────────────────────────────────────────
  static Future<void> savePharmacyLocation(double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pharmacy_latitude', lat);
    await prefs.setDouble('pharmacy_longitude', lng);
  }

  static Future<Map<String, double>?> getPharmacyLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('pharmacy_latitude');
    final lng = prefs.getDouble('pharmacy_longitude');
    if (lat == null || lng == null) return null;
    return {'latitude': lat, 'longitude': lng};
  }

  static Future<void> clearPharmacyLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pharmacy_latitude');
    await prefs.remove('pharmacy_longitude');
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