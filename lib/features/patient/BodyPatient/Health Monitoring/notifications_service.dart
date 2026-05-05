// notifications_service.dart

// ✅ Global مشترك بين كل الملفات
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> initNotifications() async {
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);
  await notificationsPlugin.initialize(initSettings);
}

Future<void> showNotification(String title, String body) async {
  const AndroidNotificationDetails androidDetails =
      AndroidNotificationDetails(
    'health_channel',
    'Health Alerts',
    importance: Importance.max,
    priority: Priority.high,
  );
  await notificationsPlugin.show(
    0, title, body,
    const NotificationDetails(android: androidDetails),
  );
}