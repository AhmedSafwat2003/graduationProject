// ═══════════════════════════════════════════════════════════════════
//  📁 lib/core/providers/app_badge_provider.dart
//  Provider موحد للإشعارات والشات مع دعم Push Notifications
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── نموذج الإشعار ───────────────────────────────────────────────
class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final String referenceType;
  final String referenceId;
  bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.referenceType,
    required this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) =>
      NotificationModel(
        id: j['id'] ?? '',
        title: _translateTitle(j['title'] ?? ''),
        body: _translateBody(j['body'] ?? ''),
        type: j['type'] ?? '',
        referenceType: j['referenceType'] ?? '',
        referenceId: j['referenceId'] ?? '',
        isRead: j['isRead'] ?? false,
        createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
      );

  // ─── ترجمة العناوين ───────────────────────────────────────────
  static String _translateTitle(String t) {
    const map = {
      'New Scan Request': 'طلب تحليل جديد',
      'Scan Request Cancelled': 'تم إلغاء طلب التحليل',
      'Scan Request Cancelled By Doctor': 'تم إلغاء طلب التحليل من الدكتور',
      'Scan Result Ready': 'نتيجة التحليل جاهزة',
      'Appointment Confirmed': 'تأكيد موعد',
      'Appointment Cancelled': 'إلغاء موعد',
      'Appointment Reminder': 'تذكير موعد',
      'New Message': 'رسالة جديدة',
      'New Order': 'طلب جديد',
      'Order Ready': 'الطلب جاهز',
      'Order Cancelled': 'تم إلغاء الطلب',
      'Payment Successful': 'تم الدفع بنجاح',
    };
    return map[t] ?? t;
  }

  // ─── ترجمة النصوص ─────────────────────────────────────────────
  static String _translateBody(String b) {
    // ترجمة الجمل الكاملة
    const exact = {
      'Your doctor requested BrainTumorDetection images.':
          'طلب منك الدكتور صور BrainTumorDetection.',
      'The doctor cancelled your scan request.':
          'قام الدكتور بإلغاء طلب التحليل الخاص بك.',
      'Your scan result is now available.':
          'نتيجة تحليلك أصبحت متاحة الآن.',
      'Your appointment has been confirmed.': 'تم تأكيد موعدك.',
      'Your appointment has been cancelled.': 'تم إلغاء موعدك.',
      'You have a new message.': 'لديك رسالة جديدة.',
      'Your order is ready for pickup.': 'طلبك جاهز للاستلام.',
      'Your order has been cancelled.': 'تم إلغاء طلبك.',
    };
    if (exact.containsKey(b)) return exact[b]!;

    // ترجمة جزئية للعبارات الشائعة
    return b
        .replaceAll('Your doctor requested', 'طلب منك الدكتور')
        .replaceAll('images.', 'صور.')
        .replaceAll('The doctor cancelled', 'قام الدكتور بإلغاء')
        .replaceAll('your scan request.', 'طلب التحليل الخاص بك.')
        .replaceAll('BrainTumorDetection', 'كشف أورام المخ')
        .replaceAll('is now available', 'أصبح متاحاً الآن')
        .replaceAll('has been confirmed', 'تم تأكيده')
        .replaceAll('has been cancelled', 'تم إلغاؤه')
        .replaceAll('You have a new', 'لديك')
        .replaceAll('new message', 'رسالة جديدة');
  }
}

// ─── Notification API Service ─────────────────────────────────────
class NotificationApiService {
  static const _base = 'https://medix.runasp.net';
  static const _tokenKey = 'auth_token';

  static final _dio = Dio(BaseOptions(
    baseUrl: _base,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<Options> _opts() async {
    final tok = await _token();
    return Options(
      headers: {if (tok != null) 'Authorization': 'Bearer $tok'},
      validateStatus: (s) => s != null && s < 600,
    );
  }

  /// POST /api/Notifcation/GetMyNotifcation
  static Future<List<NotificationModel>> getNotifications() async {
    try {
      final r = await _dio.post(
        '/api/Notifcation/GetMyNotifcation',
        options: await _opts(),
      );
      if (r.statusCode == 200 && r.data is List) {
        return (r.data as List)
            .map((e) => NotificationModel.fromJson(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// POST /api/Notifcation/GetUnreadCount
  static Future<int> getUnreadCount() async {
    try {
      final r = await _dio.post(
        '/api/Notifcation/GetUnreadCount',
        options: await _opts(),
      );
      if (r.statusCode == 200) {
        return int.tryParse(r.data.toString()) ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  /// POST /api/Notifcation/MarkAsRead
  static Future<bool> markAsRead(String notificationId) async {
    try {
      final r = await _dio.post(
        '/api/Notifcation/MarkAsRead',
        queryParameters: {'NotificationId': notificationId},
        options: await _opts(),
      );
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

// ─── Unified Badge Provider ───────────────────────────────────────
class AppBadgeProvider extends ChangeNotifier {
  static final AppBadgeProvider _i = AppBadgeProvider._();
  factory AppBadgeProvider() => _i;
  AppBadgeProvider._();

  int _notifUnread = 0;
  int _chatUnread = 0;

  int get notifUnread => _notifUnread;
  int get chatUnread => _chatUnread;
  int get totalUnread => _notifUnread + _chatUnread;

  Timer? _timer;

  // ─── Local Notifications Setup ───────────────────────────────
  static final _localNotif = FlutterLocalNotificationsPlugin();
  static bool _localNotifInit = false;

  static Future<void> initLocalNotifications() async {
    if (_localNotifInit) return;
    _localNotifInit = true;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotif.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // طلب إذن الإشعارات على Android 13+
    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotif.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }
  }

  static Future<void> _showLocalNotification(
      NotificationModel n, int id) async {
    const android = AndroidNotificationDetails(
      'medix_channel',
      'إشعارات Medix',
      channelDescription: 'إشعارات التطبيق',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    await _localNotif.show(
      id,
      n.title,
      n.body,
      const NotificationDetails(android: android, iOS: ios),
    );
  }

  // ─── Start Polling ────────────────────────────────────────────
  void startPolling() {
    _fetchAll();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _fetchAll());
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  // ─── Fetch Both ───────────────────────────────────────────────
  Future<void> _fetchAll() async {
    await Future.wait([_fetchNotifications(), _fetchChatUnread()]);
  }

  // Saved IDs to detect new notifications
  final Set<String> _knownIds = {};

  Future<void> _fetchNotifications() async {
    try {
      final notifs = await NotificationApiService.getNotifications();
      final unread = notifs.where((n) => !n.isRead).length;

      // اكتشاف الإشعارات الجديدة وإرسالها كـ push
      for (final n in notifs) {
        if (!n.isRead && !_knownIds.contains(n.id)) {
          _knownIds.add(n.id);
          // لا نرسل push للإشعارات القديمة عند أول تحميل
          if (_knownIds.length > notifs.length) {
            await _showLocalNotification(n, n.id.hashCode.abs());
          }
        }
      }
      // أضف كل IDs للـ known بعد أول تحميل
      _knownIds.addAll(notifs.map((n) => n.id));

      if (unread != _notifUnread) {
        _notifUnread = unread;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _fetchChatUnread() async {
    try {
      // نجيب عدد الـ unread من conversations
      final convs = await ChatApiService.getConversations();
      final total = convs.fold<int>(0, (s, c) => s + c.unreadCount);
      if (total != _chatUnread) {
        _chatUnread = total;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> refresh() => _fetchAll();

  void clearNotifBadge() {
    if (_notifUnread != 0) {
      _notifUnread = 0;
      notifyListeners();
    }
  }

  void clearChatBadge() {
    if (_chatUnread != 0) {
      _chatUnread = 0;
      notifyListeners();
    }
  }

  void incrementChat() {
    _chatUnread++;
    notifyListeners();
  }
}

// Stub لو مش موجود عندك — غيّر الـ import بالمسار الصح
// ignore: non_constant_identifier_names
class ChatApiService {
  static Future<List<_Conv>> getConversations() async => [];
}

class _Conv {
  final int unreadCount;
  _Conv(this.unreadCount);
}

// ═══════════════════════════════════════════════════════════════════
//  📁 lib/features/patient/BodyPatient/Notifications/notification_page.dart
// ═══════════════════════════════════════════════════════════════════

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage>
    with SingleTickerProviderStateMixin {
  List<NotificationModel> _all = [];
  List<NotificationModel> _filtered = [];
  bool _loading = true;
  String _selectedFilter = 'الكل';
  DateTime? _lastUpdate;

  final _filters = ['الكل', 'غير مقروءة', 'التحاليل', 'المواعيد', 'الطلبات'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final notifs = await NotificationApiService.getNotifications();
    // ترتيب من الأحدث للأقدم
    notifs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    setState(() {
      _all = notifs;
      _lastUpdate = DateTime.now();
      _loading = false;
    });
    _applyFilter(_selectedFilter);

    // امسح البادج
    AppBadgeProvider().clearNotifBadge();
  }

  void _applyFilter(String f) {
    setState(() {
      _selectedFilter = f;
      switch (f) {
        case 'غير مقروءة':
          _filtered = _all.where((n) => !n.isRead).toList();
          break;
        case 'التحاليل':
          _filtered = _all
              .where((n) =>
                  n.type.toLowerCase().contains('scan') ||
                  n.referenceType == 'ScanRequest')
              .toList();
          break;
        case 'المواعيد':
          _filtered = _all
              .where((n) => n.type.toLowerCase().contains('appointment'))
              .toList();
          break;
        case 'الطلبات':
          _filtered = _all
              .where((n) => n.type.toLowerCase().contains('order'))
              .toList();
          break;
        default:
          _filtered = List.from(_all);
      }
    });
  }

  Future<void> _markRead(NotificationModel n) async {
    if (n.isRead) return;
    final ok = await NotificationApiService.markAsRead(n.id);
    if (ok) {
      setState(() => n.isRead = true);
      AppBadgeProvider().refresh();
    }
  }

  void _openDetail(NotificationModel n) {
    _markRead(n);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NotifDetailSheet(notif: n, onMarkRead: () => _markRead(n)),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    return '${dt.day} ${_monthAr(dt.month)} ${dt.year}';
  }

  String _monthAr(int m) {
    const months = [
      '', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return months[m];
  }

  int get _unreadCount => _all.where((n) => !n.isRead).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF0165FB)))
                : _filtered.isEmpty
                    ? _buildEmpty()
                    : _buildList(),
          ),
          if (_lastUpdate != null) _buildLastUpdate(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      shadowColor: Colors.grey.shade200,
      title: Text(
        'الإشعارات',
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.black87,
        ),
      ),
      centerTitle: true,
      actions: [
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined,
                  color: Colors.black87, size: 26),
              onPressed: _load,
            ),
            if (_unreadCount > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                      color: Colors.red, shape: BoxShape.circle),
                  child: Text(
                    '$_unreadCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true, // RTL
        child: Row(
          children: _filters.map((f) {
            final isActive = _selectedFilter == f;
            final count = f == 'غير مقروءة' ? _unreadCount : null;
            return GestureDetector(
              onTap: () => _applyFilter(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF0165FB)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      f,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color:
                            isActive ? Colors.white : Colors.grey.shade700,
                      ),
                    ),
                    if (count != null && count > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white
                              : const Color(0xFF0165FB),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isActive
                                ? const Color(0xFF0165FB)
                                : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFF0165FB),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _buildCard(_filtered[i]),
      ),
    );
  }

  Widget _buildCard(NotificationModel n) {
    final info = _notifTypeInfo(n.type);
    return GestureDetector(
      onTap: () => _openDetail(n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: n.isRead ? Colors.white : const Color(0xFFEEF4FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: n.isRead
                ? Colors.grey.shade100
                : const Color(0xFF0165FB).withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // الأيقونة
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: info.bgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(info.icon, color: info.iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              // المحتوى
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: Color(0xFF0165FB),
                                shape: BoxShape.circle),
                          )
                        else
                          const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 15,
                              fontWeight: n.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                              color: Colors.black87,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.body,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _timeAgo(n.createdAt),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: Colors.grey.shade400,
                      ),
                      textAlign: TextAlign.right,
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

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'لا توجد إشعارات',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'عندما تصل إشعارات جديدة ستظهر هنا',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('تحديث',
                style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0165FB),
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastUpdate() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _load,
            child: const Icon(Icons.refresh,
                size: 14, color: Color(0xFF0165FB)),
          ),
          const SizedBox(width: 6),
          Text(
            'آخر تحديث: منذ دقيقة',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  _NotifTypeInfo _notifTypeInfo(String type) {
    final t = type.toLowerCase();
    if (t.contains('scan')) {
      if (t.contains('cancel')) {
        return _NotifTypeInfo(
          Icons.cancel_outlined,
          const Color(0xFFFFEEEE),
          Colors.red,
        );
      }
      if (t.contains('result') || t.contains('ready')) {
        return _NotifTypeInfo(
          Icons.science_outlined,
          const Color(0xFFEEFFF4),
          Colors.green,
        );
      }
      return _NotifTypeInfo(
        Icons.assignment_outlined,
        const Color(0xFFFFEEF5),
        Colors.pink,
      );
    }
    if (t.contains('appointment')) {
      return _NotifTypeInfo(
        Icons.calendar_today_outlined,
        const Color(0xFFF3EEFF),
        Colors.purple,
      );
    }
    if (t.contains('order')) {
      return _NotifTypeInfo(
        Icons.shopping_cart_outlined,
        const Color(0xFFFFF4EE),
        Colors.orange,
      );
    }
    if (t.contains('message') || t.contains('chat')) {
      return _NotifTypeInfo(
        Icons.chat_bubble_outline,
        const Color(0xFFEEF4FF),
        const Color(0xFF0165FB),
      );
    }
    if (t.contains('payment')) {
      return _NotifTypeInfo(
        Icons.payment_outlined,
        const Color(0xFFEEFFF4),
        Colors.teal,
      );
    }
    return _NotifTypeInfo(
      Icons.info_outline,
      const Color(0xFFFFF8EE),
      Colors.amber,
    );
  }
}

class _NotifTypeInfo {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  const _NotifTypeInfo(this.icon, this.bgColor, this.iconColor);
}

// ─── Detail Bottom Sheet ──────────────────────────────────────────
class _NotifDetailSheet extends StatefulWidget {
  final NotificationModel notif;
  final VoidCallback onMarkRead;
  const _NotifDetailSheet({required this.notif, required this.onMarkRead});

  @override
  State<_NotifDetailSheet> createState() => _NotifDetailSheetState();
}

class _NotifDetailSheetState extends State<_NotifDetailSheet> {
  @override
  Widget build(BuildContext context) {
    final n = widget.notif;
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          controller: ctrl,
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 20),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
              // Icon
              _buildTypeIcon(n.type),
              const SizedBox(height: 16),
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  n.title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              // Body
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  n.body,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    color: Colors.grey.shade600,
                    height: 1.7,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              // Info rows
              _infoRow('النوع', _typeLabel(n.type)),
              _infoRow('المرجع', n.referenceType),
              _infoRow(
                  'تاريخ ووقت الإشعار',
                  '${n.createdAt.day} يوليو ${n.createdAt.year} - '
                      '${n.createdAt.hour.toString().padLeft(2, '0')}:'
                      '${n.createdAt.minute.toString().padLeft(2, '0')} ص'),
              const SizedBox(height: 24),
              // Mark as read button
              if (!n.isRead)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        widget.onMarkRead();
                        setState(() {});
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 20),
                      label: const Text(
                        'تحديد كمقروء',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0165FB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    final t = type.toLowerCase();
    IconData icon;
    Color bg, ic;

    if (t.contains('scan') && t.contains('cancel')) {
      icon = Icons.cancel_outlined;
      bg = const Color(0xFFFFEEEE);
      ic = Colors.red;
    } else if (t.contains('scan')) {
      icon = Icons.assignment_outlined;
      bg = const Color(0xFFFFEEF5);
      ic = Colors.pink;
    } else if (t.contains('appointment')) {
      icon = Icons.calendar_today_outlined;
      bg = const Color(0xFFF3EEFF);
      ic = Colors.purple;
    } else if (t.contains('order')) {
      icon = Icons.shopping_cart_outlined;
      bg = const Color(0xFFFFF4EE);
      ic = Colors.orange;
    } else {
      icon = Icons.notifications_outlined;
      bg = const Color(0xFFEEF4FF);
      ic = const Color(0xFF0165FB);
    }

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: ic, size: 34),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  String _typeLabel(String type) {
    final t = type.toLowerCase();
    if (t.contains('scan')) return 'طلب تحليل';
    if (t.contains('appointment')) return 'موعد';
    if (t.contains('order')) return 'طلب';
    if (t.contains('message')) return 'رسالة';
    return 'إشعار';
  }
}

// ═══════════════════════════════════════════════════════════════════
//  📁 lib/features/patient/BottomPages/bottom_navigation_bar_page.dart
//  BottomNav موحد مع بادج الإشعارات + الشات + Home bell
// ═══════════════════════════════════════════════════════════════════

class BottomNavigationBarPage extends StatefulWidget {
  const BottomNavigationBarPage({super.key});

  @override
  State<BottomNavigationBarPage> createState() =>
      _BottomNavigationBarPageState();
}

class _BottomNavigationBarPageState extends State<BottomNavigationBarPage> {
  int _currentIndex = 0;
  final _badge = AppBadgeProvider();

  // ← ضع صفحاتك الحقيقية هنا
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      PatientHome(onNotifTap: () => _onTabTap(2)), // ← Home
      const Placeholder(), // Doctors
      const ChatsPage(),   // Chat
      const NotificationPage(), // Notifications ← صفحة الإشعارات
      const Placeholder(), // Profile
    ];

    _badge.addListener(_rebuild);
    AppBadgeProvider.initLocalNotifications().then((_) {
      _badge.startPolling();
    });
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _badge.removeListener(_rebuild);
    super.dispose();
  }

  void _onTabTap(int i) {
    setState(() => _currentIndex = i);
    if (i == 2) _badge.clearChatBadge();        // شات
    if (i == 3) {
      _badge.clearNotifBadge();                  // إشعارات
      _badge.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: _buildNav(),
    );
  }

  Widget _buildNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 65,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _tab(Icons.home_outlined, Icons.home, 'الرئيسية', 0),
              _tab(Icons.medical_services_outlined, Icons.medical_services,
                  'الأطباء', 1),
              _tabBadge(Icons.chat_bubble_outline, Icons.chat_bubble,
                  'المحادثات', 2, _badge.chatUnread),
              _tabBadge(Icons.notifications_outlined, Icons.notifications,
                  'الإشعارات', 3, _badge.notifUnread),
              _tab(Icons.person_outline, Icons.person, 'حسابي', 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(IconData off, IconData on, String label, int i) {
    final active = _currentIndex == i;
    return GestureDetector(
      onTap: () => _onTabTap(i),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? on : off,
                color: active ? const Color(0xFF0165FB) : Colors.grey,
                size: 26),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: active ? const Color(0xFF0165FB) : Colors.grey,
                    fontWeight:
                        active ? FontWeight.w700 : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  Widget _tabBadge(
      IconData off, IconData on, String label, int i, int count) {
    final active = _currentIndex == i;
    return GestureDetector(
      onTap: () => _onTabTap(i),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(active ? on : off,
                    color: active ? const Color(0xFF0165FB) : Colors.grey,
                    size: 26),
                if (count > 0)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (c, a) =>
                          ScaleTransition(scale: a, child: c),
                      child: Container(
                        key: ValueKey(count),
                        padding: EdgeInsets.symmetric(
                            horizontal: count > 9 ? 5 : 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          count > 99 ? '+99' : '$count',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Cairo'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: active ? const Color(0xFF0165FB) : Colors.grey,
                    fontWeight:
                        active ? FontWeight.w700 : FontWeight.normal)),
          ],
        ),
      ),
    );
  }
}

// ─── PatientHome stub ─────────────────────────────────────────────
// غيّر ده بالـ import الحقيقي — فقط أضف onNotifTap للـ constructor
class PatientHome extends StatelessWidget {
  final VoidCallback? onNotifTap;
  const PatientHome({super.key, this.onNotifTap});

  @override
  Widget build(BuildContext context) {
    // في patient_home.dart الحقيقي:
    // استبدل أيقونة الجرس بـ:
    // _NotifBell(onTap: widget.onNotifTap)
    return const Placeholder();
  }
}

// ─── NotifBell widget — ضعه في PatientHome ───────────────────────
class NotifBell extends StatelessWidget {
  final VoidCallback? onTap;
  const NotifBell({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppBadgeProvider(),
      builder: (_, __) {
        final count = AppBadgeProvider().notifUnread;
        return GestureDetector(
          onTap: onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.circle_notifications_outlined,
                  size: 35, color: Colors.black),
              if (count > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: Container(
                      key: ValueKey(count),
                      padding: EdgeInsets.symmetric(
                          horizontal: count > 9 ? 5 : 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        count > 99 ? '+99' : '$count',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Cairo'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// stub لـ ChatsPage
class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});
  @override
  Widget build(BuildContext context) => const Placeholder();
}

// ═══════════════════════════════════════════════════════════════════
//  📌 pubspec.yaml dependencies المطلوبة
// ═══════════════════════════════════════════════════════════════════
//
//  flutter_local_notifications: ^17.0.0
//
// ═══════════════════════════════════════════════════════════════════
//  📌 خطوات التطبيق
// ═══════════════════════════════════════════════════════════════════
//
//  1️⃣ في main.dart:
//     await AppBadgeProvider.initLocalNotifications();
//     AppBadgeProvider().startPolling();
//
//  2️⃣ في patient_home.dart — استبدل أيقونة الجرس بـ:
//     NotifBell(onTap: () => /* انتقل لتاب الإشعارات */)
//
//  3️⃣ في android/app/src/main/AndroidManifest.xml أضف:
//     <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
//
//  4️⃣ في patient_home.dart أضف onNotifTap للـ constructor
//     وبرر بيه للـ BottomNav عشان يفتح تاب الإشعارات
//
// ═══════════════════════════════════════════════════════════════════