import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/notification_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/notification_model.dart';


class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late Future<List<NotificationModel>> notifFuture;
  int unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifs();
  }

  void _loadNotifs() {
    setState(() {
      notifFuture = NotificationApiService.getNotifications();
    });
    NotificationApiService.getUnreadCount().then((count) {
      if (mounted) setState(() => unreadCount = count);
    });
  }

  IconData _getTypeIcon(String type) {
    if (type.contains('Order')) return Icons.shopping_cart;
    if (type.contains('Scan')) return Icons.document_scanner;
    if (type.contains('Chat')) return Icons.chat;
    if (type.contains('Prescription')) return Icons.medication;
    return Icons.notifications;
  }

  Color _getTypeColor(String type) {
    if (type.contains('Order')) return Colors.orange;
    if (type.contains('Scan')) return Colors.purple;
    if (type.contains('Chat')) return Colors.blue;
    if (type.contains('Prescription')) return Colors.green;
    return const Color(0xFF1A73E8);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Row(
          children: [
            const Text('الإشعارات', style: TextStyle(fontWeight: FontWeight.bold)),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 10,
                backgroundColor: Colors.red,
                child: Text('$unreadCount', style: const TextStyle(fontSize: 10, color: Colors.white)),
              ),
            ],
          ],
        ),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadNotifs)],
      ),
      body: FutureBuilder<List<NotificationModel>>(
        future: notifFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('خطأ: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('لا توجد إشعارات', style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final notif = snapshot.data![index];
              final typeColor = _getTypeColor(notif.type);

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: notif.isRead ? Colors.white : const Color(0xFFE8F0FE),
                  borderRadius: BorderRadius.circular(14),
                  border: notif.isRead
                      ? null
                      : Border.all(color: const Color(0xFF1A73E8).withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getTypeIcon(notif.type), color: typeColor, size: 22),
                  ),
                  title: Text(
                    notif.title,
                    style: TextStyle(
                      fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold,
                      fontSize: 14,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        notif.body,
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notif.createdAt.length >= 16 ? notif.createdAt.substring(0, 16).replaceAll('T', ' ') : notif.createdAt,
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                  trailing: notif.isRead
                      ? null
                      : Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Color(0xFF1A73E8),
                            shape: BoxShape.circle,
                          ),
                        ),
                  onTap: () async {
                    if (!notif.isRead) {
                      await NotificationApiService.markAsRead(notif.id);
                      _loadNotifs();
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}