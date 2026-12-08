import 'dart:convert';
import 'dart:io';
import 'package:graduation_project/features/pharmacy/Parmacy/api_constants.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:http/http.dart' as http;

class AuthApiService {
  // ── Headers ─────────────────────────────────────────────────

  static Future<Map<String, String>> _getAuthHeader() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'accept': 'text/plain',
    };
  }

  static Future<Map<String, String>> _getJsonHeaders() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'accept': 'text/plain',
    };
  }

  // ── تسجيل الخروج ─────────────────────────────────────────────
  // POST /api/Authentication/LogOut
  // Body (multipart): RefreshToken
  static Future<bool> logOut(String refreshToken) async {
    final authHeader = await _getAuthHeader();

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/Authentication/LogOut'),
    );
    request.headers.addAll(authHeader);
    request.fields['RefreshToken'] = refreshToken;

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('LogOut status: ${response.statusCode}');
    print('LogOut body:   ${response.body}');

    return response.statusCode == 200;
  }

  // ── تحديث الملف الشخصي ───────────────────────────────────────
  // PUT /api/Authentication/UpdateProfile
  // Body (multipart): ProfileDTO.UserName, Email, Governorate, Address, City, Img
  static Future<Map<String, dynamic>> updateProfile({
    required String userName,
    required String email,
    required String governorate,
    required String address,
    required String city,
    File? image,
  }) async {
    final authHeader = await _getAuthHeader();

    var request = http.MultipartRequest(
      'PUT',
      Uri.parse('${ApiConstants.baseUrl}/Authentication/UpdateProfile'),
    );
    request.headers.addAll(authHeader);

    request.fields['ProfileDTO.UserName']   = userName;
    request.fields['ProfileDTO.Email']      = email;
    request.fields['ProfileDTO.Governorate'] = governorate;
    request.fields['ProfileDTO.Address']    = address;
    request.fields['ProfileDTO.City']       = city;

    if (image != null) {
      request.files.add(
        await http.MultipartFile.fromPath('ProfileDTO.Img', image.path),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('UpdateProfile status: ${response.statusCode}');
    print('UpdateProfile body:   ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return {
        'success': data['iSucsses'] == true,
        'message': data['message'] ?? '',
      };
    }
    return {
      'success': false,
      'message': 'خطأ في الخادم (${response.statusCode})',
    };
  }

  // ── تغيير كلمة المرور ─────────────────────────────────────────
  // PUT /api/Authentication/ChangePasssword   ← (typo intentional, matches API)
  // Body (multipart): PasswordDTO.OldPassword, PasswordDTO.NewPassword
  static Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final authHeader = await _getAuthHeader();

    var request = http.MultipartRequest(
      'PUT',
      Uri.parse('${ApiConstants.baseUrl}/Authentication/ChangePasssword'),
    );
    request.headers.addAll(authHeader);

    request.fields['PasswordDTO.OldPassword'] = oldPassword;
    request.fields['PasswordDTO.NewPassword'] = newPassword;

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('ChangePassword status: ${response.statusCode}');
    print('ChangePassword body:   ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return {
        'success': data['iSucsses'] == true,
        'message': data['message'] ?? '',
      };
    }
    return {
      'success': false,
      'message': 'خطأ في الخادم (${response.statusCode})',
    };
  }

  // ── جلب التعليقات ─────────────────────────────────────────────
  // GET /api/Authentication/GetAllComments?TargetId=
  static Future<List<UserComment>> getComments(String targetId) async {
    final response = await http.get(
      Uri.parse(
        '${ApiConstants.baseUrl}/Authentication/GetAllComments?TargetId=$targetId',
      ),
      headers: await _getJsonHeaders(),
    );

    print('GetComments status: ${response.statusCode}');
    print('GetComments body:   ${response.body}');

    if (response.statusCode == 200) {
      final list = json.decode(response.body) as List;
      return list.map((c) => UserComment.fromJson(c)).toList();
    }
    throw Exception(
      'Comments error (${response.statusCode}): ${response.body}',
    );
  }
}