import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/notification_model.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:http/http.dart' as http;
import 'api_constants.dart';

class NotificationApiService {
  static Future<Map<String, String>> _getHeaders() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    if (token!.isEmpty) {
      throw Exception('لا يوجد token — يرجى تسجيل الدخول أولاً');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'accept': '*/*',
    };
  }

  // ── جلب كل الإشعارات ────────────────────────────────────────
  // API: POST /api/Notifcation/GetMyNotifcation  (بدون body)
  static Future<List<NotificationModel>> getNotifications() async {
    final headers = await _getHeaders();

    debugPrint('--- GetNotifications ---');
    debugPrint('Token: ${headers['Authorization']}');

    final response = await http.post(
      Uri.parse('${ApiConstants.baseUrl}/Notifcation/GetMyNotifcation'),
      headers: headers,
    );

    debugPrint('Status: ${response.statusCode}');
    debugPrint('Body: ${response.body}');

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      // FIX: الـ API ممكن يرجع List مباشرة أو object فيه $values
      List<dynamic> list;
      if (decoded is List) {
        list = decoded;
      } else if (decoded is Map && decoded.containsKey('\$values')) {
        list = decoded['\$values'] as List;
      } else if (decoded is Map && decoded.containsKey('data')) {
        list = decoded['data'] as List;
      } else if (decoded is Map) {
        // لو object واحد فقط
        list = [decoded];
      } else {
        list = [];
      }

      return list
          .map((model) =>
              NotificationModel.fromJson(model as Map<String, dynamic>))
          .toList();
    }

    throw Exception(
        'Notifications error (${response.statusCode}): ${response.body}');
  }

  // ── عدد الإشعارات غير المقروءة ──────────────────────────────
  static Future<int> getUnreadCount() async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/Notifcation/GetUnreadCount'),
        headers: headers,
      );

      debugPrint('UnreadCount status: ${response.statusCode}');
      debugPrint('UnreadCount body: ${response.body}');

      if (response.statusCode == 200) {
        // الـ API بيرجع رقم كـ string أو int
        final body = response.body.trim();
        return int.tryParse(body) ?? 0;
      }
    } catch (e) {
      debugPrint('GetUnreadCount error: $e');
    }
    return 0;
  }

  // ── تعليم إشعار كمقروء ──────────────────────────────────────
  static Future<bool> markAsRead(String id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(
            '${ApiConstants.baseUrl}/Notifcation/MarkAsRead?NotificationId=$id'),
        headers: headers,
      );

      debugPrint('MarkAsRead status: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('MarkAsRead error: $e');
      return false;
    }
  }
}