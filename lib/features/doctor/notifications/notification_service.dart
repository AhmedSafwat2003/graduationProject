// lib/features/doctor/notifications/notification_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _base = 'https://medix.runasp.net/api';

class DoctorNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final String referenceType;
  final String referenceId;
  final bool isRead;
  final String createdAt;

  DoctorNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.referenceType,
    required this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  factory DoctorNotification.fromJson(Map<String, dynamic> j) =>
      DoctorNotification(
        id:            j['id']            ?? '',
        title:         j['title']         ?? '',
        body:          j['body']          ?? '',
        type:          j['type']          ?? '',
        referenceType: j['referenceType'] ?? '',
        referenceId:   j['referenceId']   ?? '',
        isRead:        j['isRead']        ?? false,
        createdAt:     j['createdAt']     ?? '',
      );

  String get timeAgo {
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1)  return 'الآن';
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours   < 24) return 'منذ ${diff.inHours} ساعة';
      return 'منذ ${diff.inDays} يوم';
    } catch (_) {
      return '';
    }
  }
}

class NotificationService {
  static Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('doctor_access_token') ??
           p.getString('access_token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await _token();
    return {
      'accept': '*/*',
      'Authorization': 'Bearer $token',
    };
  }

  // POST /api/Notifcation/GetMyNotifcation
  static Future<List<DoctorNotification>> getNotifications() async {
    final res = await http.post(
      Uri.parse('$_base/Notifcation/GetMyNotifcation'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List;
      return list.map((e) => DoctorNotification.fromJson(e)).toList();
    }
    return [];
  }

  // POST /api/Notifcation/GetUnreadCount
  static Future<int> getUnreadCount() async {
    final res = await http.post(
      Uri.parse('$_base/Notifcation/GetUnreadCount'),
      headers: await _headers(),
    );
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as num).toInt();
    }
    return 0;
  }

  // POST /api/Notifcation/MarkAsRead?NotificationId=...
  static Future<bool> markAsRead(String notificationId) async {
    final uri = Uri.parse('$_base/Notifcation/MarkAsRead')
        .replace(queryParameters: {'NotificationId': notificationId});
    final res = await http.post(uri, headers: await _headers());
    return res.statusCode == 200;
  }
}