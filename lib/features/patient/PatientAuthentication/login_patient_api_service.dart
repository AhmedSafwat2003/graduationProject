// lib/features/patient/patient_api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPatientApiService {
  static const String baseUrl = 'https://medix.runasp.net';
  static const String _tokenKey = 'auth_token';
  static const String _refreshKey = 'refresh_token';
  static const String _userTypeKey = 'user_type';

  static const String loginEndpoint = '/api/Authentication/LogIn';
  static const String refreshTokenEndpoint = '/api/Authentication/RefreshToken';
  static const String logoutEndpoint = '/api/Authentication/Logout';
  static const String searchDoctorsEndpoint = '/api/Patient/GetDoctorsBySearch';
  static const String specializationsEndpoint =
      '/api/Registeration/GetAllSpecialization';
  static const String profileEndpoint = '/api/Patient/Profile';
  // ✅ Forget & Reset Password Endpoints
  static const String forgetPasswordEndpoint =
      '/api/Authentication/ForgetPasssword'; // 3 s's كما هو في الـ API
  static const String resetPasswordEndpoint =
      '/api/Authentication/ResetPassword';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  static bool _initialized = false;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;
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
              final newToken = await getAccessToken();
              final opts = Options(
                method: error.requestOptions.method,
                headers: {
                  ...Map.from(error.requestOptions.headers),
                  'Authorization': 'Bearer $newToken',
                },
              );
              final response = await _dio.request(
                error.requestOptions.path,
                data: error.requestOptions.data,
                queryParameters: error.requestOptions.queryParameters,
                options: opts,
              );
              return handler.resolve(response);
            }
          }
          return handler.next(error);
        },
        onResponse: (response, handler) => handler.next(response),
      ),
    );
  }

  // ── Login ────────────────────────────────────────────────────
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
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final accessToken = data['accessToken'];
        if (accessToken == null) {
          return {'success': false, 'message': 'لم يتم إرجاع Token'};
        }

        final tokenData = _parseJwt(accessToken);
        final role = tokenData['role'] ??
            tokenData[
                'http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
            tokenData['Role'];

        print('✅ Patient Login - Role: $role');

        await _saveToken(_tokenKey, accessToken);
        if (data['refreshToken'] != null) {
          await _saveToken(_refreshKey, data['refreshToken']);
        }
        await _saveToken(_userTypeKey, role?.toString() ?? 'Patient');

        return {
          'success': true,
          'data': data,
          'role': role,
          'message': data['message'] ?? 'تم تسجيل الدخول بنجاح',
        };
      }
      return {'success': false, 'message': 'فشل تسجيل الدخول'};
    } on DioException catch (e) {
      return _handleError(e);
    } on SocketException {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Get Patient Profile ──────────────────────────────────────
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await getAccessToken();
      print('🔵 [Patient] جلب بيانات البروفايل...');

      final response = await _dio.get(
        profileEndpoint,
        options: Options(
          headers: {
            'accept': 'text/plain',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ [Profile] Status: ${response.statusCode}');
      print('✅ [Profile] Data:   ${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
          return {
            'success': true,
            'fullName': data['fullName']?.toString() ?? '',
            'img': data['img']?.toString() ?? '',
            'raw': data,
          };
        }
        return {'success': false, 'message': 'صيغة بيانات غير متوقعة'};
      }

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'انتهت الجلسة، يرجى تسجيل الدخول من جديد',
          'unauthorized': true,
        };
      }

      return {
        'success': false,
        'message': 'فشل جلب البروفايل (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ✅ بناء رابط الصورة الكامل
  static String getFullImageUrl(String? imgPath) {
    if (imgPath == null || imgPath.trim().isEmpty) return '';
    if (imgPath.startsWith('http://') || imgPath.startsWith('https://')) {
      return imgPath;
    }
    if (imgPath.startsWith('/')) return '$baseUrl$imgPath';
    return '$baseUrl/$imgPath';
  }

  // ── Forget Password ──────────────────────────────────────────
  // POST /api/Authentication/ForgetPasssword
  // Body: multipart/form-data → Email: string
  // Response: { "iSucsses": true, "message": "..." }
  static Future<Map<String, dynamic>> forgetPassword({
    required String email,
  }) async {
    try {
      print('🔵 [ForgetPassword] إرسال طلب استعادة كلمة السر للإيميل: $email');

      final formData = FormData.fromMap({'Email': email});

      final response = await _dio.post(
        forgetPasswordEndpoint,
        data: formData,
        options: Options(
          headers: {'accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ [ForgetPassword] Status: ${response.statusCode}');
      print('✅ [ForgetPassword] Data:   ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map) {
          final success = data['iSucsses'] ?? data['isSuccess'] ?? false;
          return {
            'success': success,
            'message': data['message'] ??
                (success ? 'تم إرسال رابط إعادة التعيين' : 'فشل الإرسال'),
          };
        }
        return {'success': true, 'message': 'تم إرسال رابط إعادة التعيين'};
      }

      return {
        'success': false,
        'message': 'البريد الإلكتروني غير مسجل (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } on SocketException {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Reset Password ───────────────────────────────────────────
  // PUT /api/Authentication/ResetPassword
  // Body: multipart/form-data
  //   ResetDto.UserId      → string (من الإيميل)
  //   ResetDto.Token       → string (من الإيميل)
  //   ResetDto.NewPassword → string
  // Response: { "iSucsses": true, "message": "..." }
  static Future<Map<String, dynamic>> resetPassword({
    required String userId,
    required String token,
    required String newPassword,
  }) async {
    try {
      print('🔵 [ResetPassword] إعادة تعيين كلمة السر | userId: $userId');

      final formData = FormData.fromMap({
        'ResetDto.UserId': userId,
        'ResetDto.Token': token,
        'ResetDto.NewPassword': newPassword,
      });

      final response = await _dio.put(
        resetPasswordEndpoint,
        data: formData,
        options: Options(
          headers: {'accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ [ResetPassword] Status: ${response.statusCode}');
      print('✅ [ResetPassword] Data:   ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map) {
          final success = data['iSucsses'] ?? data['isSuccess'] ?? false;
          return {
            'success': success,
            'message': data['message'] ??
                (success
                    ? 'تم إعادة تعيين كلمة السر بنجاح'
                    : 'فشل إعادة التعيين'),
          };
        }
        return {'success': true, 'message': 'تم إعادة تعيين كلمة السر بنجاح'};
      }

      final data = response.data;
      String msg = 'فشل إعادة التعيين (${response.statusCode})';
      if (data is Map) {
        msg = data['message'] ?? data['title'] ?? msg;
      }
      return {'success': false, 'message': msg};
    } on DioException catch (e) {
      return _handleError(e);
    } on SocketException {
      return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Search Doctors ───────────────────────────────────────────
  static Future<Map<String, dynamic>> searchDoctors({
    String? name,
    required String specializationId,
    required String city,
    required String governorate,
    String? rate,
    int page = 1,
  }) async {
    try {
      final token = await getAccessToken();

      print('========================================');
      print('🔵 [Patient] البحث عن دكاترة...');
      print('  SpecializationId: $specializationId');
      print('  City: $city | Governorate: $governorate');
      print('  Token موجود: ${token != null}');
      print('========================================');

      final queryParams = <String, dynamic>{
        'searching.SpecilzationId': specializationId,
        'searching.City': city,
        'searching.Governorate': governorate,
        'page': page.toString(),
      };
      if (name != null && name.isNotEmpty) queryParams['searching.Name'] = name;
      if (rate != null && rate.isNotEmpty) queryParams['searching.Rate'] = rate;

      final response = await _dio.get(
        searchDoctorsEndpoint,
        queryParameters: queryParams,
        options: Options(
          headers: {
            'accept': 'text/plain',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('✅ Status: ${response.statusCode}');
      print('✅ Data: ${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> doctors = [];
        if (data is List) {
          doctors = data;
        } else if (data is Map) {
          doctors =
              (data['data'] ?? data['items'] ?? data['doctors'] ?? []) as List;
          if (doctors.isEmpty && data.containsKey('id')) doctors = [data];
        }
        print('✅ عدد الدكاترة: ${doctors.length}');
        return {'success': true, 'data': doctors};
      }

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'يجب تسجيل الدخول أولاً',
          'unauthorized': true,
        };
      }

      return {
        'success': false,
        'message': 'لا توجد نتائج (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Get Specializations ──────────────────────────────────────
  static Future<Map<String, dynamic>> getSpecializations() async {
    try {
      final response = await _dio.post(
        specializationsEndpoint,
        options: Options(headers: {'Accept': 'application/json'}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<Map<String, dynamic>> specs = [];
        if (data is List) {
          specs = data.map((e) => Map<String, dynamic>.from(e)).toList();
        } else if (data is Map && data.containsKey('data')) {
          specs = (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return {'success': true, 'data': specs};
      }
      return {'success': false, 'message': 'فشل جلب التخصصات'};
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Register Patient ─────────────────────────────────────────
  static Future<Map<String, dynamic>> registerPatient({
    required String fName,
    required String mName,
    required String lName,
    required String ssn,
    required String userName,
    required String email,
    required String phoneNumber,
    required int gender,
    File? image,
    required String birthDate,
    required int governorate,
    required String addressInDetails,
    required String city,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      print('🔵 [REGISTER] بدء تسجيل المريض...');

      final formData = FormData.fromMap({
        'PatientDTO.FName': fName,
        'PatientDTO.MName': mName,
        'PatientDTO.LName': lName,
        'PatientDTO.SSN': ssn,
        'PatientDTO.UserName': userName,
        'PatientDTO.Email': email,
        'PatientDTO.PhoneNumber': phoneNumber,
        'PatientDTO.Gender': gender,
        'PatientDTO.BirthDate': birthDate,
        'PatientDTO.Governorate': governorate,
        'PatientDTO.AddressInDetails': addressInDetails,
        'PatientDTO.City': city,
        'PatientDTO.Password': password,
        'PatientDTO.ConfirmPassword': confirmPassword,
      });

      if (image != null) {
        formData.files.add(MapEntry(
          'PatientDTO.Img',
          await MultipartFile.fromFile(image.path,
              filename: image.path.split('/').last),
        ));
      }

      final response = await _dio.post(
        '/api/Registeration/RegisterPatient',
        data: formData,
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      print('📥 [REGISTER] Status: ${response.statusCode}');
      print('📥 [REGISTER] Data: ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data?['message'] ?? 'تم إنشاء الحساب بنجاح',
        };
      }

      final errorData = response.data;
      String errorMsg = 'فشل إنشاء الحساب (${response.statusCode})';
      if (errorData is Map) {
        errorMsg = errorData['message'] ??
            errorData['title'] ??
            errorData['Message'] ??
            errorMsg;
        if (errorData['errors'] is Map) {
          final msgs = <String>[];
          (errorData['errors'] as Map).forEach((k, v) {
            if (v is List)
              msgs.addAll(v.map((e) => e.toString()));
            else
              msgs.add(v.toString());
          });
          if (msgs.isNotEmpty) errorMsg = msgs.join('\n');
        }
      } else if (errorData is String && errorData.isNotEmpty) {
        errorMsg = errorData;
      }
      return {'success': false, 'message': errorMsg};
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ غير متوقع: ${e.toString()}'};
    }
  }

  // ── Send Confirmation Email Type (OTP or Link) ───────────────
  static Future<Map<String, dynamic>> sendConfirmationEmailType({
    required String userId,
    required String type,
  }) async {
    try {
      print('🔵 [Patient] إرسال طريقة التحقق: $type | userId: $userId');

      final response = await _dio.post(
        '/api/Registeration/ConfirmationEmailType',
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
        'message': 'فشل الإرسال (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Verify OTP ───────────────────────────────────────────────
  static Future<Map<String, dynamic>> verifyOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      print('🔵 [Patient] التحقق بالـ OTP | userId: $userId | otp: $otp');

      final response = await _dio.post(
        '/api/Registeration/VerifyOTP',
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
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Verify Email via Link ────────────────────────────────────
  static Future<Map<String, dynamic>> verifyEmail({
    required String userId,
    required String token,
  }) async {
    try {
      final response = await _dio.post(
        '/api/Registeration/VerifyEmail',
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

      final data = response.data;
      String msg = 'فشل التحقق';
      if (data is Map) msg = data['message'] ?? data['title'] ?? msg;
      return {'success': false, 'message': msg};
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Token ────────────────────────────────────────────────────
  static Future<String?> getAccessToken() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<String?> getRefreshToken() async =>
      (await SharedPreferences.getInstance()).getString(_refreshKey);

  static Future<bool> isLoggedIn() async {
    final t = await getAccessToken();
    return t != null && t.isNotEmpty;
  }
// ─── Remember Me ───────────────────────────────────────
static const String _keyRememberMe    = 'patient_remember_me';
static const String _keySavedEmail    = 'patient_saved_email';
static const String _keySavedPassword = 'patient_saved_password';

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
  static Future<String?> getUserType() async =>
      (await SharedPreferences.getInstance()).getString(_userTypeKey);

  static Future<void> _saveToken(String key, String value) async =>
      (await SharedPreferences.getInstance()).setString(key, value);

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_userTypeKey);
  }

  // ── Refresh ──────────────────────────────────────────────────
  static Future<bool> _refreshAccessToken() async {
    try {
      final refresh =
          (await SharedPreferences.getInstance()).getString(_refreshKey);
      if (refresh == null || refresh.isEmpty) return false;
      final response = await _dio.post(
        refreshTokenEndpoint,
        data: {'refreshToken': refresh},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.data['accessToken'] != null) {
          await _saveToken(_tokenKey, response.data['accessToken']);
        }
        if (response.data['refreshToken'] != null) {
          await _saveToken(_refreshKey, response.data['refreshToken']);
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── JWT Decode ───────────────────────────────────────────────
  static Map<String, dynamic> _parseJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final payload = base64Url.normalize(parts[1]);
      return json.decode(utf8.decode(base64Url.decode(payload)));
    } catch (_) {
      return {};
    }
  }

  // ── Error Handler ────────────────────────────────────────────
  static Map<String, dynamic> _handleError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاتصال'};
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاستجابة'};
    }
    if (e.response != null) {
      final d = e.response?.data;
      String msg = 'حدث خطأ';
      if (d is Map)
        msg = d['message'] ?? d['title'] ?? msg;
      else if (d is String)
        msg = d;
      return {
        'success': false,
        'message': msg,
        'statusCode': e.response?.statusCode,
      };
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
}