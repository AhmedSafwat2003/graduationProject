import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
class BookingApiServiceNurse {
  static const String baseUrl = 'https://medix.runasp.net';
  // Helper method to retrieve token
  static Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ??
                  prefs.getString('token') ??
                  prefs.getString('auth_token') ??
                  prefs.getString('jwt') ??
                  prefs.getString('tokenKey') ??
                  prefs.getString('userToken');
    if (token == null) {
      throw Exception('NO_TOKEN');
    }
    return token;
  }
  // Clear Session (Logout helper)
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('access_token_expiration');
    await prefs.remove('refresh_token_expiration');
    await prefs.remove('user_type');
    await prefs.remove('token');
    await prefs.remove('auth_token');
    await prefs.remove('jwt');
    await prefs.remove('tokenKey');
    await prefs.remove('userToken');
    await prefs.remove('refreshToken');
  }
  // GET /api/Nurse/profile
  static Future<Map<String, dynamic>> getNurseProfile() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/profile'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تحميل الملف الشخصي: ${response.statusCode}');
    }
  }
  // GET /api/Nurse/pending-bookings
  // ✅ تحسين: بنضيف رقم status code + جزء من رد السيرفر في رسالة الخطأ
  // عشان تقدري تشخصي المشكلة (403 صلاحيات - 404 مسار غلط - 500 سيرفر...)
// GET /api/Nurse/pending-bookings
  static Future<List<dynamic>> getPendingBookings() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/pending-bookings'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else if (response.statusCode == 404) {
      // ✅ السيرفر بيرجع 404 لما مفيش حجوزات معلقة، ده مش خطأ
      return [];
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception(
          'فشل تحميل الحجوزات المعلقة (كود: ${response.statusCode}) - ${_shorten(response.body)}');
    }
  }

  // GET /api/Nurse/Confirmed-bookings
  static Future<List<dynamic>> getConfirmedBookings() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/Confirmed-bookings'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else if (response.statusCode == 404) {
      // ✅ السيرفر بيرجع 404 لما مفيش حجوزات مؤكدة، ده مش خطأ
      return [];
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception(
          'فشل تحميل الحجوزات المؤكدة (كود: ${response.statusCode}) - ${_shorten(response.body)}');
    }
  }

  // GET /api/Nurse/Completed-bookings
  static Future<List<dynamic>> getCompletedBookings() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/Completed-bookings'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else if (response.statusCode == 404) {
      // ✅ السيرفر بيرجع 404 لما مفيش حجوزات مكتملة، ده مش خطأ
      return [];
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception(
          'فشل تحميل الحجوزات المكتملة (كود: ${response.statusCode}) - ${_shorten(response.body)}');
    }
  }
  // Helper: يقصّر رد السيرفر عشان يتعرض في رسالة خطأ مقروءة
  static String _shorten(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return 'لا يوجد رد من السيرفر';
    return trimmed.length > 150 ? '${trimmed.substring(0, 150)}...' : trimmed;
  }
  // PUT /api/Nurse/UpdateBookingStatus?bookingId=...
  // Request body: multipart/form-data with field request="Confirmed" or "Cancelled"
  static Future<Map<String, dynamic>> updateBookingStatus(String bookingId, String status) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/api/Nurse/UpdateBookingStatus?bookingId=$bookingId');
    
    final request = http.MultipartRequest('PUT', uri)
      ..headers.addAll({
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      })
      ..fields['request'] = status;
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تعديل حالة الحجز: ${response.statusCode}');
    }
  }
  // PUT /api/Nurse/booking-complete/{bookingId}
  static Future<Map<String, dynamic>> completeBooking(String bookingId) async {
    final token = await _getToken();
    final response = await http.put(
      Uri.parse('$baseUrl/api/Nurse/booking-complete/$bookingId'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل إكمال الحجز: ${response.statusCode}');
    }
  }
  // PUT /api/Nurse/EditPrice
  static Future<bool> updatePrice(double newPrice) async {
    final token = await _getToken();
    final response = await http.put(
      Uri.parse('$baseUrl/api/Nurse/EditPrice?NewPrice=$newPrice'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      // The API returns literal text true or a JSON object representing response
      final body = response.body.trim();
      if (body == 'true') {
        return true;
      }
      try {
        final parsed = json.decode(response.body);
        if (parsed is Map && parsed.containsKey('iSucsses')) {
          return parsed['iSucsses'] == true;
        }
      } catch (_) {}
      return true;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تعديل السعر: ${response.statusCode}');
    }
  }
  // GET /api/Nurse/GetAllServicesForNurse
// GET /api/Nurse/GetAllServicesForNurse
  static Future<List<dynamic>> getAllServicesForNurse() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/GetAllServicesForNurse'),
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      final parsed = json.decode(response.body);
      if (parsed['iSucsses'] == true) {
        return parsed['obj'] as List<dynamic>? ?? [];
      }
      // لو رجع 200 وiSucsses:false، برضه مش خطأ حقيقي (مفيش خدمات لسه)
      return [];
    } else if (response.statusCode == 400) {
      // ✅ السيرفر بيرجع 400 مع "No Service For You" لما الممرض
      // لسه معندوش أي خدمة مضافة، ده مش خطأ، فبنرجع ليستة فاضية
      return [];
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception(
          'فشل جلب خدمات الممرض: ${response.statusCode} - ${_shorten(response.body)}');
    }
   }
  // GET /api/Nurse/GetAllServices
  static Future<List<dynamic>> getAllServices() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/GetAllServices'),
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception(
          'فشل جلب جميع الخدمات: ${response.statusCode} - ${_shorten(response.body)}');
    }
  }
  // GET /api/Nurse/AddServicesForNurse?ServicesIds=...
  // In ASP.NET Core, arrays in queries are passed as multiple parameters: ServicesIds=id1&ServicesIds=id2
  static Future<bool> addServicesForNurse(List<String> serviceIds) async {
    final token = await _getToken();
    
    // Construct query parameters
    final queryBuffer = StringBuffer();
    for (int i = 0; i < serviceIds.length; i++) {
      if (i > 0) queryBuffer.write('&');
      queryBuffer.write('ServicesIds=${Uri.encodeComponent(serviceIds[i])}');
    }
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/AddServicesForNurse?${queryBuffer.toString()}'),
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      final parsed = json.decode(response.body);
      return parsed['iSucsses'] == true;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل إضافة الخدمات: ${response.statusCode}');
    }
  }
  // GET /api/Nurse/RemoveServicesForNurse?ServicesId=...
  static Future<bool> removeServiceForNurse(String serviceId) async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Nurse/RemoveServicesForNurse?ServicesId=$serviceId'),
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      final parsed = json.decode(response.body);
      return parsed['iSucsses'] == true;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل إزالة الخدمة: ${response.statusCode}');
    }
  }
  // POST /api/Authentication/LogOut
  // Request body: multipart/form-data with field RefreshToken
  static Future<void> logout(String refreshToken) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/api/Authentication/LogOut');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      })
      ..fields['RefreshToken'] = refreshToken;
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200 || response.statusCode == 204) {
      await clearSession();
    } else {
      throw Exception('فشل تسجيل الخروج: ${response.body}');
    }
  }
  // PUT /api/Authentication/UpdateProfile
  // Request body: multipart/form-data
  static Future<bool> updateProfile({
    required String userName,
    required String email,
    required String governorate,
    required String city,
    required String address,
    List<int>? imageBytes,
    String? imageName,
  }) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/api/Authentication/UpdateProfile');
    final request = http.MultipartRequest('PUT', uri)
      ..headers.addAll({
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      })
      ..fields['ProfileDTO.UserName'] = userName
      ..fields['ProfileDTO.Email'] = email
      ..fields['ProfileDTO.Governorate'] = governorate
      ..fields['ProfileDTO.City'] = city
      ..fields['ProfileDTO.Address'] = address;
    if (imageBytes != null && imageName != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'ProfileDTO.Img',
          imageBytes,
          filename: imageName,
        ),
      );
    }
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      final parsed = json.decode(response.body);
      return parsed['iSucsses'] == true;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تحديث الحساب: ${response.statusCode}');
    }
  }
  // PUT /api/Authentication/ChangePasssword
  // Request body: multipart/form-data
  static Future<bool> changePassword(String oldPassword, String newPassword) async {
    final token = await _getToken();
    final uri = Uri.parse('$baseUrl/api/Authentication/ChangePasssword');
    final request = http.MultipartRequest('PUT', uri)
      ..headers.addAll({
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      })
      ..fields['PasswordDTO.OldPassword'] = oldPassword
      ..fields['PasswordDTO.NewPassword'] = newPassword;
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      final parsed = json.decode(response.body);
      return parsed['iSucsses'] == true;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تغيير كلمة المرور: ${response.statusCode}');
    }
  }
  // GET /api/Authentication/GetAllComments?TargetId=...
  static Future<List<dynamic>> getAllComments(String targetId) async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/Authentication/GetAllComments?TargetId=$targetId'),
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else if (response.statusCode == 401) {
      throw Exception('UNAUTHORIZED');
    } else {
      throw Exception('فشل تحميل التعليقات');
    }
  }
}