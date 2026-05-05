// lib/features/doctor/doctor_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DoctorApiService {
  static const String baseUrl = 'https://medix.runasp.net';
  static const String loginEndpoint = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint = '/api/Authentication/Logout';
  static const String registerDoctorEndpoint = '/api/Registeration/RegisterDoctor';
  static const String specializationsEndpoint = '/api/Registeration/GetAllSpecialization';
  static const String searchDoctorsEndpoint = '/api/Patient/GetDoctorsBySearch';

  // ✅ Email Verification Endpoints
  static const String confirmationEmailTypeEndpoint =
      '/api/Registeration/ConfirmationEmailType';
  static const String verifyEmailEndpoint =
      '/api/Registeration/VerifyEmail';
  static const String verifyOtpEndpoint =
      '/api/Registeration/VerifyOTP';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  static bool _isRefreshing = false;
  static final List<Completer<bool>> _pendingRequests = [];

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
            final refreshed = await _refreshAccessToken();
            if (refreshed) {
              final opts = Options(
                method: error.requestOptions.method,
                headers: Map.from(error.requestOptions.headers),
              );
              opts.headers!['Authorization'] =
                  'Bearer ${await getAccessToken()}';
              final response = await _dio.request(
                error.requestOptions.path,
                data: error.requestOptions.data,
                queryParameters: error.requestOptions.queryParameters,
                options: opts,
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
      ),
    );
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));
  }

  static Map<String, dynamic> _parseJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) throw Exception('Invalid token');
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final resp = utf8.decode(base64Url.decode(normalized));
      return json.decode(resp);
    } catch (e) {
      return {};
    }
  }

  // ============================================
  // Login
  // ============================================
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        loginEndpoint,
        data: {'User.Email': email, 'User.Password': password},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final accessToken = data['accessToken'];
        if (accessToken == null) {
          return {'success': false, 'message': 'لم يتم إرجاع Token'};
        }

        final tokenData = _parseJwt(accessToken);
        String? role = tokenData['role'] ??
            tokenData[
                'http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
            tokenData['Role'];

        if (role != null && role.toLowerCase() != 'doctor') {
          return {
            'success': false,
            'message': 'هذا الحساب غير مسجل كطبيب ($role)'
          };
        }

        await _saveAccessToken(accessToken);
        if (data['refreshToken'] != null)
          await _saveRefreshToken(data['refreshToken']);
        if (data['accessTokenExpiration'] != null) {
          await _saveAccessTokenExpiration(data['accessTokenExpiration']);
        }
        if (data['refreshTokenExpiration'] != null) {
          await _saveRefreshTokenExpiration(data['refreshTokenExpiration']);
        }
        await _saveUserType(role ?? 'Doctor');

        return {
          'success': true,
          'data': data,
          'message': data['message'] ?? 'تم تسجيل الدخول بنجاح',
        };
      }
      return {
        'success': false,
        'message': _extractErrorMessage(response.data, response.statusCode)
      };
    } on DioException catch (e) {
      return _handleDioError(e);
    } on SocketException {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // Get Specializations → POST
  // ============================================
  static Future<Map<String, dynamic>> getSpecializations() async {
    try {
      print('🔵 جلب التخصصات بـ POST...');

      final response = await _dio.post(
        specializationsEndpoint,
        options: Options(
          headers: {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ Status: ${response.statusCode}');
      print('✅ Data: ${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<Map<String, dynamic>> specializations = [];

        if (data is List) {
          specializations =
              data.map((e) => Map<String, dynamic>.from(e)).toList();
        } else if (data is Map && data.containsKey('data')) {
          specializations = (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }

        return {'success': true, 'data': specializations};
      }
      return {'success': false, 'message': 'فشل جلب التخصصات'};
    } on DioException catch (e) {
      print('❌ Error: ${e.message} | ${e.response?.data}');
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // ✅ FIXED: Register Doctor - تعديل شامل
  // ============================================
  static Future<Map<String, dynamic>> registerDoctor({
    required String fName,
    required String mName,
    required String lName,
    required String ssn,
    required String userName,
    required String email,
    required int gender,
    File? profileImage,
    required String birthDate,
    required int governorate,
    required String city,
    required String addressInDetails,
    required String phone,
    required String experence,
    required String degree,
    File? certificationImage,
    File? credentialsImage,
    required String specializationId,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      print('🔵 Register Doctor Started');
      print('  fName: $fName');
      print('  mName: $mName');
      print('  lName: $lName');
      print('  ssn: $ssn');
      print('  userName: $userName');
      print('  email: $email');
      print('  gender: $gender');
      print('  birthDate: $birthDate');
      print('  governorate: $governorate');
      print('  city: $city');
      print('  addressInDetails: $addressInDetails');
      print('  phone: $phone');
      print('  experence: $experence');
      print('  degree: $degree');
      print('  specializationId: $specializationId');
      print('  hasProfileImage: ${profileImage != null}');
      print('  hasCertificationImage: ${certificationImage != null}');
      print('  hasCredentialsImage: ${credentialsImage != null}');

      // ✅ التحقق من وجود الصور قبل رفعها
      if (profileImage != null && !await profileImage.exists()) {
        return {'success': false, 'message': 'الصورة الشخصية غير موجودة'};
      }
      if (certificationImage != null && !await certificationImage.exists()) {
        return {'success': false, 'message': 'صورة الشهادة غير موجودة'};
      }
      if (credentialsImage != null && !await credentialsImage.exists()) {
        return {'success': false, 'message': 'صورة الترخيص غير موجودة'};
      }

      // ✅ بناء الـ FormData بشكل صحيح
      final Map<String, dynamic> fields = {
        'Doctor.FName': fName,
        'Doctor.MName': mName,
        'Doctor.LName': lName,
        'Doctor.SSN': ssn,
        'Doctor.UserName': userName,
        'Doctor.Email': email,
        'Doctor.Gender': gender,
        'Doctor.BirthDate': birthDate,
        'Doctor.Governorate': governorate,
        'Doctor.City': city,
        'Doctor.AddressInDetails': addressInDetails,
        'Doctor.Phone': phone,
        'Doctor.Experence': experence,
        'Doctor.Degree': degree,
        'Doctor.SpecializationId': specializationId,
        'Doctor.Password': password,
        'Doctor.ConfirmPassword': confirmPassword,
      };

      final formData = FormData.fromMap(fields);

      // ✅ إضافة الصور
      if (profileImage != null) {
        final fileName = profileImage.path.split('/').last;
        formData.files.add(MapEntry(
          'Doctor.Img',
          await MultipartFile.fromFile(profileImage.path, filename: fileName),
        ));
        print('  📸 Profile image added: $fileName');
      }

      if (certificationImage != null) {
        final fileName = certificationImage.path.split('/').last;
        formData.files.add(MapEntry(
          'Doctor.CertificationImg',
          await MultipartFile.fromFile(certificationImage.path,
              filename: fileName),
        ));
        print('  📸 Certification image added: $fileName');
      }

      if (credentialsImage != null) {
        final fileName = credentialsImage.path.split('/').last;
        formData.files.add(MapEntry(
          'Doctor.CrediateImg',
          await MultipartFile.fromFile(credentialsImage.path,
              filename: fileName),
        ));
        print('  📸 Credentials image added: $fileName');
      }

      print('🚀 Sending registration request...');

      final response = await _dio.post(
        registerDoctorEndpoint,
        data: formData,
        options: Options(
          // ✅ لا تضع Content-Type يدوياً مع FormData — Dio بيتولاه تلقائياً
          headers: {'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
        ),
      );

      print('📥 Register Response Status: ${response.statusCode}');
      print('📥 Register Response Data: ${response.data}');
      print('📥 Register Response Headers: ${response.headers}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;

        // ✅ التحقق من نجاح العملية في الـ response body
        if (responseData is Map) {
          final isSuccess = responseData['iSucsses'] ??
              responseData['isSuccess'] ??
              responseData['success'] ??
              responseData['IsSuccess'];

          // لو الـ API صراحةً بيقول فشل
          if (isSuccess == false) {
            final msg = _extractErrorMessage(responseData, response.statusCode);
            print('❌ API returned success=false: $msg');
            return {'success': false, 'message': msg};
          }

          final message = responseData['message']?.toString() ??
              responseData['Message']?.toString();

          // ✅ لو الرسالة تحتوي على "not Created" أو ما شابه
          if (message != null &&
              (message.toLowerCase().contains('not created') ||
                  message.toLowerCase().contains('failed') ||
                  message.toLowerCase().contains('error'))) {
            print('❌ API message indicates failure: $message');
            return {'success': false, 'message': message};
          }
        }

        // ✅ 200/201 مع response body يدل على نجاح
        return {
          'success': true,
          'data': responseData,
          'message': 'تم إنشاء الحساب بنجاح',
        };
      }

      // ✅ أي status code غير 200/201
      final errorMsg = _extractErrorMessage(response.data, response.statusCode);
      print('❌ Registration failed with status ${response.statusCode}: $errorMsg');
      return {'success': false, 'message': errorMsg};
    } on DioException catch (e) {
      print('❌ DioException in registerDoctor: ${e.message}');
      print('❌ DioException response: ${e.response?.data}');
      return _handleDioError(e);
    } catch (e) {
      print('❌ Exception in registerDoctor: $e');
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // ✅ FIXED: استخراج رسالة الخطأ من أي شكل للـ response
  // ============================================
  static String _extractErrorMessage(dynamic data, int? statusCode) {
    if (data == null) return 'حدث خطأ (كود: $statusCode)';

    if (data is String && data.isNotEmpty) {
      return data;
    }

    if (data is Map) {
      // جرب كل المفاتيح الممكنة للرسالة
      final msgKeys = ['message', 'Message', 'title', 'Title', 'error', 'Error', 'detail'];
      for (final key in msgKeys) {
        if (data[key] != null && data[key].toString().isNotEmpty) {
          return data[key].toString();
        }
      }

      // الـ errors object
      if (data['errors'] != null) {
        if (data['errors'] is Map) {
          final msgs = <String>[];
          (data['errors'] as Map).forEach((k, v) {
            if (v is List) {
              msgs.addAll(v.map((e) => e.toString()));
            } else {
              msgs.add(v.toString());
            }
          });
          if (msgs.isNotEmpty) return msgs.join('\n');
        } else if (data['errors'] is List) {
          return (data['errors'] as List).join('\n');
        } else if (data['errors'] is String) {
          return data['errors'];
        }
      }

      // لو فيه obj أو data فيها رسالة
      if (data['obj'] is Map) {
        return _extractErrorMessage(data['obj'], statusCode);
      }
    }

    return 'حدث خطأ غير متوقع (كود: $statusCode)';
  }

  // ============================================
  // ✅ Send Confirmation Email Type (OTP or Link)
  // ============================================
  static Future<Map<String, dynamic>> sendConfirmationEmailType({
    required String userId,
    required String type,
  }) async {
    try {
      print('🔵 إرسال طريقة التحقق: $type | userId: $userId');

      final response = await _dio.post(
        confirmationEmailTypeEndpoint,
        queryParameters: {
          'TypeDTO.UserId': userId,
          'TypeDTO.Type': type,
        },
        options: Options(
          headers: {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ Status: ${response.statusCode}');
      print('✅ Data: ${response.data}');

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
        'message': _extractErrorMessage(response.data, response.statusCode)
      };
    } on DioException catch (e) {
      print('❌ Error: ${e.message} | ${e.response?.data}');
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // ✅ Verify Email via Link Token
  // ============================================
  static Future<Map<String, dynamic>> verifyEmail({
    required String userId,
    required String token,
  }) async {
    try {
      final response = await _dio.post(
        verifyEmailEndpoint,
        queryParameters: {
          'UserId': userId,
          'Token': token,
        },
        options: Options(
          headers: {'Accept': 'application/json'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'تم التحقق من الإيميل بنجاح'};
      }
      return {
        'success': false,
        'message': _extractErrorMessage(response.data, response.statusCode)
      };
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // ✅ Verify OTP
  // ============================================
  static Future<Map<String, dynamic>> verifyOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      print('🔵 التحقق بالـ OTP | userId: $userId | otp: $otp');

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
      print('✅ Verify OTP Data: ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'تم التحقق بنجاح! مرحباً بك'};
      }
      return {
        'success': false,
        'message': _extractErrorMessage(response.data, response.statusCode)
      };
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // Refresh Token
  // ============================================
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
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data['accessToken'] != null)
          await _saveAccessToken(data['accessToken']);
        if (data['refreshToken'] != null)
          await _saveRefreshToken(data['refreshToken']);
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

  // ============================================
  // Logout
  // ============================================
  static Future<Map<String, dynamic>> logout() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _dio.post(
          logoutEndpoint,
          data: {'refreshToken': refreshToken},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            validateStatus: (s) => s != null && s < 600,
          ),
        );
      }
    } catch (e) {
      print('⚠️ Logout error: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('access_token_expiration');
    await prefs.remove('refresh_token_expiration');
    await prefs.remove('user_type');
    _dio.options.headers.remove('Authorization');
    return {'success': true, 'message': 'تم تسجيل الخروج'};
  }

  // ============================================
  // Helper Methods
  // ============================================
  static Future<Map<String, dynamic>> getWithAuth(String endpoint,
      {Map<String, String>? queryParameters}) async {
    try {
      final response =
          await _dio.get(endpoint, queryParameters: queryParameters);
      if (response.statusCode == 200)
        return {'success': true, 'data': response.data};
      return {'success': false, 'message': 'خطأ في جلب البيانات'};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  static Future<Map<String, dynamic>> postWithAuth(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(endpoint, data: data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'خطأ في العملية'};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ============================================
  // Token Management
  // ============================================
  static Future<void> _saveAccessToken(String t) async =>
      (await SharedPreferences.getInstance()).setString('access_token', t);

  static Future<void> _saveRefreshToken(String t) async =>
      (await SharedPreferences.getInstance()).setString('refresh_token', t);

  static Future<void> _saveAccessTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('access_token_expiration', t);

  static Future<void> _saveRefreshTokenExpiration(String t) async =>
      (await SharedPreferences.getInstance())
          .setString('refresh_token_expiration', t);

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

  // ============================================
  // ✅ FIXED: Error Handling - أشمل وأدق
  // ============================================
  static Map<String, dynamic> _handleDioError(DioException e) {
    print('🔴 DioException type: ${e.type}');
    print('🔴 DioException message: ${e.message}');
    print('🔴 DioException response status: ${e.response?.statusCode}');
    print('🔴 DioException response data: ${e.response?.data}');

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاتصال - تأكد من الإنترنت'};
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return {'success': false, 'message': 'انتهت مهلة استقبال البيانات'};
    }
    if (e.type == DioExceptionType.connectionError) {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    }

    if (e.response != null) {
      final statusCode = e.response?.statusCode;
      final errorData = e.response?.data;

      // ✅ استخدم الدالة الموحدة لاستخراج الرسالة
      String msg = _extractErrorMessage(errorData, statusCode);

      // رسائل خاصة لكل status code
      if (statusCode == 400) {
        return {
          'success': false,
          'message': msg.isNotEmpty ? msg : 'بيانات غير صحيحة - تأكد من المدخلات',
          'statusCode': statusCode,
        };
      }
      if (statusCode == 409) {
        return {
          'success': false,
          'message': msg.isNotEmpty
              ? msg
              : 'البريد الإلكتروني أو اسم المستخدم أو الرقم القومي مسجل بالفعل',
          'statusCode': statusCode,
        };
      }
      if (statusCode == 422) {
        return {
          'success': false,
          'message': msg.isNotEmpty ? msg : 'بيانات غير صالحة',
          'statusCode': statusCode,
        };
      }
      if (statusCode == 500) {
        return {
          'success': false,
          'message': 'خطأ في الخادم - حاول مرة أخرى لاحقاً',
          'statusCode': statusCode,
        };
      }

      return {
        'success': false,
        'message': msg,
        'statusCode': statusCode,
      };
    }

    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت أو تعذر الوصول للخادم'};
  }
}