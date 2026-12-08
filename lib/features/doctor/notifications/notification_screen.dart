// lib/features/doctor/notifications/doctor_notifications_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'notification_service.dart';

class DoctorNotificationsScreen extends StatefulWidget {
  const DoctorNotificationsScreen({super.key});

  @override
  State<DoctorNotificationsScreen> createState() =>
      _DoctorNotificationsScreenState();
}

class _DoctorNotificationsScreenState
    extends State<DoctorNotificationsScreen> {
  static const Color _bg    = Color(0xFF0D1B2A);
  static const Color _card  = Color(0xFF1E2A3A);
  static const Color _green = Color(0xFF4CAF82);
  static const Color _blue  = Color(0xFF0165FB);

  List<DoctorNotification> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await NotificationService.getNotifications();
      if (mounted) setState(() => _notifications = list);
    } catch (_) {}
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _markRead(DoctorNotification n) async {
    if (n.isRead) return;
    await NotificationService.markAsRead(n.id);
    setState(() {
      final idx = _notifications.indexWhere((x) => x.id == n.id);
      if (idx != -1) {
        _notifications[idx] = DoctorNotification(
          id: n.id, title: n.title, body: n.body, type: n.type,
          referenceType: n.referenceType, referenceId: n.referenceId,
          isRead: true, createdAt: n.createdAt,
        );
      }
    });
  }

  Future<void> _markAllRead() async {
    final unread = _notifications.where((n) => !n.isRead).toList();
    for (final n in unread) {
      await NotificationService.markAsRead(n.id);
    }
    setState(() {
      _notifications = _notifications.map((n) => DoctorNotification(
        id: n.id, title: n.title, body: n.body, type: n.type,
        referenceType: n.referenceType, referenceId: n.referenceId,
        isRead: true, createdAt: n.createdAt,
      )).toList();
    });
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'ScanRequestedToPatient':      return Icons.document_scanner_rounded;
      case 'ScanRequestCancelledByDoctor': return Icons.cancel_rounded;
      case 'ScanRequestApproved':         return Icons.check_circle_rounded;
      case 'ScanRequestRejected':         return Icons.block_rounded;
      case 'AppointmentBooked':           return Icons.calendar_today_rounded;
      case 'AppointmentConfirmed':        return Icons.event_available_rounded;
      case 'AppointmentCancelled':        return Icons.event_busy_rounded;
      default:                            return Icons.notifications_rounded;
    }
  }

  Color _colorFor(String type) {
    if (type.contains('Cancel') || type.contains('Reject')) return Colors.redAccent;
    if (type.contains('Approved') || type.contains('Confirmed')) return _green;
    if (type.contains('Scan'))       return Colors.purple.shade300;
    if (type.contains('Appointment')) return _blue;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          centerTitle: false,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الإشعارات',
                  style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              if (unreadCount > 0)
                Text('$unreadCount غير مقروءة',
                    style: GoogleFonts.cairo(
                        color: _green, fontSize: 12)),
            ],
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            if (unreadCount > 0)
              TextButton.icon(
                onPressed: _markAllRead,
                icon: const Icon(Icons.done_all_rounded,
                    color: _green, size: 18),
                label: Text('قراءة الكل',
                    style: GoogleFonts.cairo(color: _green, fontSize: 13)),
              ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
              onPressed: _load,
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _green))
            : _notifications.isEmpty
                ? _emptyState()
                : RefreshIndicator(
                    color: _green,
                    backgroundColor: _card,
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notifications.length,
                      itemBuilder: (_, i) =>
                          _notifCard(_notifications[i]),
                    ),
                  ),
      ),
    );
  }

  Widget _notifCard(DoctorNotification n) {
    final color = _colorFor(n.type);
    final icon  = _iconFor(n.type);

    return GestureDetector(
      onTap: () => _markRead(n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: n.isRead ? _card : _card.withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: n.isRead ? Colors.white10 : color.withOpacity(0.5),
            width: n.isRead ? 1 : 1.5,
          ),
          boxShadow: n.isRead
              ? []
              : [
                  BoxShadow(
                      color: color.withOpacity(0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // dot
              if (!n.isRead)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 6),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: color, shape: BoxShape.circle),
                  ),
                ),
              // icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              // content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(n.title,
                              style: GoogleFonts.cairo(
                                  color: n.isRead
                                      ? Colors.white70
                                      : Colors.white,
                                  fontSize: 14,
                                  fontWeight: n.isRead
                                      ? FontWeight.w500
                                      : FontWeight.bold)),
                        ),
                        Text(n.timeAgo,
                            style: GoogleFonts.cairo(
                                color: Colors.white38, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(n.body,
                        style: GoogleFonts.cairo(
                            color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(n.referenceType,
                          style: GoogleFonts.cairo(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _card,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_off_rounded,
                  color: Colors.white24, size: 48),
            ),
            const SizedBox(height: 16),
            Text('لا توجد إشعارات',
                style: GoogleFonts.cairo(
                    color: Colors.white54, fontSize: 16)),
            const SizedBox(height: 8),
            Text('ستظهر هنا إشعاراتك الجديدة',
                style: GoogleFonts.cairo(
                    color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
}