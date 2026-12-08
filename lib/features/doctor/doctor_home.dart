// lib/features/doctor/doctor_home.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/AI%20Part/ai_doctor_assistant.dart';
import 'package:graduation_project/features/doctor/chat/doctor_chat_screen.dart';
import 'package:graduation_project/features/doctor/create_prescription_screen.dart';
import 'package:graduation_project/features/doctor/doctor_appointments_screen.dart';
import 'package:graduation_project/features/doctor/doctor_patients_screen.dart';
import 'package:graduation_project/features/doctor/doctor_profile_screen.dart';
import 'package:graduation_project/features/doctor/notifications/notification_screen.dart';
import 'package:graduation_project/features/doctor/notifications/notification_service.dart';
import 'package:graduation_project/features/doctor/statistics_screen.dart';
import 'package:graduation_project/features/doctor/work_schedule_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════════
// MODELS  (unchanged)
// ══════════════════════════════════════════════════════════════════

class DoctorProfile {
  final String id;
  final String fullName;
  final String userName;
  final String email;
  final String gender;
  final String? img;
  final int age;
  final String governorate;
  final String city;
  final String address;
  final double rattingAverage;
  final String bio;
  final String phone;
  final List<String> clincNumbers;
  final String experence;
  final String degree;
  final int price;
  final double latitude;
  final double longitude;

  const DoctorProfile({
    required this.id,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    required this.age,
    required this.governorate,
    required this.city,
    required this.address,
    required this.rattingAverage,
    required this.bio,
    required this.phone,
    required this.clincNumbers,
    required this.experence,
    required this.degree,
    required this.price,
    required this.latitude,
    required this.longitude,
  });

  factory DoctorProfile.fromJson(Map<String, dynamic> j) => DoctorProfile(
        id:             j['id']?.toString()          ?? '',
        fullName:       j['fullName']?.toString()    ?? '',
        userName:       j['userName']?.toString()    ?? '',
        email:          j['email']?.toString()       ?? '',
        gender:         j['gender']?.toString()      ?? '',
        img:            j['img']?.toString(),
        age:            (j['age'] as num?)?.toInt()  ?? 0,
        governorate:    j['governorate']?.toString() ?? '',
        city:           j['city']?.toString()        ?? '',
        address:        j['address']?.toString()     ?? '',
        rattingAverage: (j['rattingAverage'] as num?)?.toDouble() ?? 0,
        bio:            j['bio']?.toString()         ?? '',
        phone:          j['phone']?.toString()       ?? '',
        clincNumbers:   (j['clincNumbers'] as List?)
                            ?.map((e) => e.toString()).toList() ?? [],
        experence:      j['experence']?.toString()   ?? '',
        degree:         j['degree']?.toString()      ?? '',
        price:          (j['price'] as num?)?.toInt() ?? 0,
        latitude:       (j['latitude'] as num?)?.toDouble() ?? 0,
        longitude:      (j['longitude'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id':             id,
        'fullName':       fullName,
        'userName':       userName,
        'email':          email,
        'gender':         gender,
        'img':            img,
        'age':            age,
        'governorate':    governorate,
        'city':           city,
        'address':        address,
        'rattingAverage': rattingAverage,
        'bio':            bio,
        'phone':          phone,
        'clincNumbers':   clincNumbers,
        'experence':      experence,
        'degree':         degree,
        'price':          price,
        'latitude':       latitude,
        'longitude':      longitude,
      };
}

class DoctorStats {
  final int totalToday;
  final int completedToday;
  final int pendingToday;
  final int cancelledToday;

  const DoctorStats({
    required this.totalToday,
    required this.completedToday,
    required this.pendingToday,
    required this.cancelledToday,
  });

  factory DoctorStats.fromJson(Map<String, dynamic> j) => DoctorStats(
        totalToday:     (j['totalToday']     as num?)?.toInt() ?? 0,
        completedToday: (j['completedToday'] as num?)?.toInt() ?? 0,
        pendingToday:   (j['pendingToday']   as num?)?.toInt() ?? 0,
        cancelledToday: (j['cancelledToday'] as num?)?.toInt() ?? 0,
      );
}

class DoctorAppointment {
  final String id;
  final String patientName;
  final String appointmentDate;
  final String startTime;
  final String status;
  final String bookingType;

  const DoctorAppointment({
    required this.id,
    required this.patientName,
    required this.appointmentDate,
    required this.startTime,
    required this.status,
    required this.bookingType,
  });

  factory DoctorAppointment.fromJson(Map<String, dynamic> j) {
    String id = '';
    for (final key in [
      'id', 'Id', 'ID', 'appointmentId', 'AppointmentId',
      'appointment_id', 'bookingId', 'BookingId', 'bookingID'
    ]) {
      final val = j[key]?.toString().trim() ?? '';
      if (val.isNotEmpty && val != 'null') { id = val; break; }
    }
    if (id.isEmpty) {
      for (final entry in j.entries) {
        final val = entry.value?.toString() ?? '';
        if (val.length == 36 && val.split('-').length == 5) { id = val; break; }
      }
    }

    String statusStr = 'Pending';
    final rawStatus = j['status'] ?? j['Status'];
    if (rawStatus is int) {
      const s = ['Pending', 'Confirmed', 'Cancelled', 'Completed'];
      statusStr = rawStatus >= 0 && rawStatus < s.length ? s[rawStatus] : 'Pending';
    } else if (rawStatus != null) {
      statusStr = rawStatus.toString();
    }

    String typeStr = 'clinic';
    final rawType = j['bookingType'] ?? j['type'] ?? j['BookingType'] ?? j['Type'];
    if (rawType is int) {
      typeStr = rawType == 1 ? 'online' : 'clinic';
    } else if (rawType != null) {
      typeStr = rawType.toString();
    }

    String dateStr = '';
    final rawDate = j['appointmentDate'] ?? j['AppointmentDate'] ??
        j['date'] ?? j['Date'] ?? j['startTime'] ?? j['StartTime'];
    if (rawDate != null) {
      final raw = rawDate.toString();
      dateStr = raw.contains('T') ? raw.split('T').first : raw;
    }

    String timeStr = '';
    final rawTime = j['startTime'] ?? j['StartTime'];
    if (rawTime is String) {
      if (rawTime.contains('T')) {
        final parts = rawTime.split('T');
        if (parts.length > 1) {
          final tp = parts[1].split(':');
          if (tp.length >= 2) timeStr = '${tp[0]}:${tp[1]}';
        }
      } else {
        timeStr = rawTime;
      }
    } else if (rawTime is Map) {
      final h = rawTime['hour'] ?? rawTime['Hour'] ?? 0;
      final m = rawTime['minute'] ?? rawTime['Minute'] ?? 0;
      timeStr = '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    return DoctorAppointment(
      id:              id,
      patientName:     (j['patientName'] ?? j['PatientName'] ?? j['patient'] ?? '').toString(),
      appointmentDate: dateStr,
      startTime:       timeStr,
      status:          statusStr,
      bookingType:     typeStr,
    );
  }

  bool get isPending   => status.toLowerCase() == 'pending';
  bool get isConfirmed => status.toLowerCase() == 'confirmed';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  String get initial => patientName.isNotEmpty ? patientName[0] : '؟';

  Color get avatarColor {
    const colors = [
      Color(0xFF6366F1), Color(0xFFF59E0B), Color(0xFF10B981),
      Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF0165FB),
    ];
    return colors[patientName.hashCode.abs() % colors.length];
  }
}

// ══════════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════════

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({Key? key}) : super(key: key);

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  static const Color _p  = Color(0xFF0165FB);
  static const Color _bg = Color(0xFFF3F4F6);

  int _selectedIndex = 0;

  DoctorProfile?          _profile;
  DoctorStats?            _stats;
  List<DoctorAppointment> _appointments = [];

  bool    _profileLoading = true;
  bool    _statsLoading   = true;
  bool    _apptsLoading   = true;
  String? _updatingId;

  // ✅ Notification badge
  int  _unreadNotifCount = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Dio _dio() => Dio(BaseOptions(
      baseUrl:        'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15)));

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token')        ??
           p.getString('access_token')      ??
           p.getString('doctor_access_token');
  }

  Future<void> _loadAll() => Future.wait([
        _loadProfile(),
        _loadStats(),
        _loadAppointments(),
        _loadUnreadNotifCount(),   // ✅ جديد
      ]);

  // ─── GET /api/Doctor/Profile ─────────────────────────────────
  Future<void> _loadProfile() async {
    setState(() => _profileLoading = true);
    try {
      final token = await _token();
      if (token == null) return;
      final resp = await _dio().get('/api/Doctor/Profile',
          options: Options(headers: {
            'accept': 'text/plain',
            'Authorization': 'Bearer $token',
          }, validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
        setState(() => _profile = DoctorProfile.fromJson(resp.data));
      }
    } catch (e) {
      debugPrint('Doctor/Profile error: $e');
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  // ─── GET /api/Doctor/stats ───────────────────────────────────
  Future<void> _loadStats() async {
    setState(() => _statsLoading = true);
    try {
      final token = await _token();
      if (token == null) return;
      final resp = await _dio().get('/api/Doctor/stats',
          options: Options(headers: {
            'accept': 'text/plain',
            'Authorization': 'Bearer $token',
          }, validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
        setState(() => _stats = DoctorStats.fromJson(resp.data));
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  // ✅ POST /api/Notifcation/GetUnreadCount
  Future<void> _loadUnreadNotifCount() async {
    try {
      final count = await NotificationService.getUnreadCount();
      if (mounted) setState(() => _unreadNotifCount = count);
    } catch (_) {}
  }

  // ─── Appointments ─────────────────────────────────────────────
  Future<void> _loadAppointments() async {
    setState(() => _apptsLoading = true);
    try {
      final token = await _token();
      if (token == null) return;

      final opts = Options(
        headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
        validateStatus: (s) => s != null && s < 600,
      );

      List<DoctorAppointment> appointments = [];
      final resp = await _dio().get('/api/Doctor/MyAppointments', options: opts);
      if (resp.statusCode == 200) {
        final raw  = resp.data;
        final list = (raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['items'] ?? []) : [])) as List;
        appointments = list.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
      }

      List<DoctorAppointment> historyAppts = [];
      try {
        final hResp = await _dio().get('/api/Doctor/history', options: opts);
        if (hResp.statusCode == 200) {
          final hRaw  = hResp.data;
          final hList = (hRaw is List ? hRaw : (hRaw is Map ? (hRaw['data'] ?? hRaw['items'] ?? []) : [])) as List;
          historyAppts = hList.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
        }
      } catch (e) {
        debugPrint('Home history error: $e');
      }

      final List<DoctorAppointment> merged = [];
      for (final appt in appointments) {
        if (appt.id.isNotEmpty) {
          merged.add(appt);
        } else {
          final match = historyAppts.where((h) =>
              h.patientName == appt.patientName &&
              h.appointmentDate == appt.appointmentDate &&
              h.id.isNotEmpty).firstOrNull;
          if (match != null) {
            merged.add(DoctorAppointment(
              id:              match.id,
              patientName:     appt.patientName,
              appointmentDate: appt.appointmentDate,
              startTime:       appt.startTime,
              status:          appt.status,
              bookingType:     appt.bookingType,
            ));
          } else {
            merged.add(appt);
          }
        }
      }

      final result = merged.isNotEmpty ? merged : historyAppts;
      setState(() => _appointments = result);
    } catch (e) {
      debugPrint('Home _loadAppointments error: $e');
    } finally {
      if (mounted) setState(() => _apptsLoading = false);
    }
  }

  // ─── Update Status ────────────────────────────────────────────
  Future<void> _updateStatus(String id, String newStatus) async {
    if (id.isEmpty) { _snack('رقم الحجز غير موجود', err: true); return; }
    setState(() => _updatingId = id);
    try {
      final token = await _token();
      if (token == null) { _snack('يجب تسجيل الدخول أولاً', err: true); return; }

      var resp = await _dio().put(
        '/api/Appointment/UpdateStatus',
        data: {'appointmentId': id, 'newStatus': newStatus},
        options: Options(headers: {
          'accept': 'text/plain', 'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        }, validateStatus: (s) => s != null && s < 600),
      );

      if (resp.statusCode != 200) {
        resp = await _dio().put(
          '/api/Appointment/UpdateStatus',
          queryParameters: {'appointmentId': id, 'newStatus': newStatus},
          options: Options(headers: {
            'accept': 'text/plain', 'Authorization': 'Bearer $token',
          }, validateStatus: (s) => s != null && s < 600),
        );
      }

      if (!mounted) return;
      if (resp.statusCode == 200) {
        _snack(newStatus == 'Confirmed' ? 'تم قبول الموعد ✅' : 'تم رفض الموعد');
        await Future.wait([_loadAppointments(), _loadStats()]);
      } else {
        _snack(_errMsg(resp.data, resp.statusCode), err: true);
      }
    } catch (_) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  String _errMsg(dynamic d, int? s) {
    if (d is Map) {
      if (d['errors'] is Map) {
        final errs = <String>[];
        (d['errors'] as Map).forEach((k, v) => errs.add('$k: ${v is List ? v.join(', ') : v}'));
        if (errs.isNotEmpty) return errs.join('\n');
      }
      final m = d['message'] ?? d['title'] ?? d['Message'];
      if (m != null) return m.toString();
    }
    if (d is String && d.isNotEmpty) return d;
    return 'خطأ ($s)';
  }

  void _snack(String msg, {bool err = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(err ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(msg, style: GoogleFonts.cairo(color: Colors.white))),
        ]),
        backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  Future<void> _openProfile() async {
    if (_profile == null) await _loadProfile();
    if (_profile == null) {
      _snack('تعذر تحميل بيانات البروفايل، حاول مرة أخرى', err: true);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => DoctorProfileScreen(profileData: _profile!.toJson())),
    );
    if (mounted) _loadProfile();
  }

  // ✅ فتح شاشة الإشعارات وإعادة تحميل العدد بعد الرجوع
  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DoctorNotificationsScreen()),
    );
    if (mounted) _loadUnreadNotifCount();
  }

  // ✅ فتح شاشة الشات
  void _openChat() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DoctorChatScreen()),
      );

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bg,
          appBar: _appBar(),
          body: RefreshIndicator(
            color: _p,
            onRefresh: _loadAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _welcomeCard(),
                  const SizedBox(height: 16),
                  _statsSection(),
                  const SizedBox(height: 16),
                  _quickActions(),
                  const SizedBox(height: 16),
                  _appointmentsSection(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _bottomNav(),
        ),
      );

  // ── AppBar ────────────────────────────────────────────────────
  AppBar _appBar() => AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: _p,
        elevation: 0,
        title: Text(
          'الصفحة الرئيسية',
          style: GoogleFonts.cairo(
              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          // rating badge
          if (_profile != null)
            Container(
              margin: const EdgeInsets.only(left: 4, top: 10, bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                const SizedBox(width: 4),
                Text(_profile!.rattingAverage.toStringAsFixed(1),
                    style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ]),
            ),

          // ✅ زر الشات
          _appBarIconBtn(
            icon: Icons.chat_bubble_outline_rounded,
            badge: null,
            onTap: _openChat,
          ),

          // ✅ زر الإشعارات مع badge
          _appBarIconBtn(
            icon: Icons.notifications_outlined,
            badge: _unreadNotifCount > 0 ? _unreadNotifCount : null,
            onTap: _openNotifications,
          ),

          // avatar البروفايل
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: GestureDetector(
              onTap: _openProfile,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white.withOpacity(.2),
                backgroundImage: _profile?.img?.isNotEmpty == true
                    ? NetworkImage(_profile!.img!)
                    : null,
                child: _profile?.img?.isNotEmpty != true
                    ? const Icon(Icons.person_rounded,
                        color: Colors.white, size: 20)
                    : null,
              ),
            ),
          ),
        ],
      );

  /// زرار أيقونة في الـ AppBar مع badge اختياري
  Widget _appBarIconBtn({
    required IconData icon,
    int? badge,
    required VoidCallback onTap,
  }) =>
      Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            icon: Icon(icon, color: Colors.white),
            onPressed: onTap,
          ),
          if (badge != null && badge > 0)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(
                    color: Color(0xFFEF4444), shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    badge > 9 ? '9+' : '$badge',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      );

  // ── Welcome Card ──────────────────────────────────────────────
  Widget _welcomeCard() {
    if (_profileLoading) return _shimmer(height: 90, radius: 16);
    final h = DateTime.now().hour;
    final greeting =
        h < 12 ? 'صباح الخير' : h < 18 ? 'مساء الخير' : 'مساء النور';

    return GestureDetector(
      onTap: _openProfile,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0047C3), Color(0xFF0165FB), Color(0xFF4D9FFF)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: _p.withOpacity(.35),
                blurRadius: 20,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Row(children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting,
                      style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: Colors.white.withOpacity(.85))),
                  const SizedBox(height: 4),
                  Text(
                    _profile != null ? 'د. ${_profile!.fullName}' : '...',
                    style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  if (_profile?.city.isNotEmpty == true) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.location_on_rounded,
                          size: 13, color: Colors.white70),
                      const SizedBox(width: 3),
                      Text(_profile!.city,
                          style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: Colors.white.withOpacity(.8))),
                    ]),
                  ],
                ]),
          ),
          const SizedBox(width: 12),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.white.withOpacity(.5), width: 2),
              color: Colors.white.withOpacity(.2),
              image: _profile?.img?.isNotEmpty == true
                  ? DecorationImage(
                      image: NetworkImage(_profile!.img!),
                      fit: BoxFit.cover)
                  : null,
            ),
            child: _profile?.img?.isNotEmpty != true
                ? const Icon(Icons.person_rounded,
                    size: 32, color: Colors.white70)
                : null,
          ),
        ]),
      ),
    );
  }

  // ── Stats ─────────────────────────────────────────────────────
  Widget _statsSection() {
    if (_statsLoading) return _shimmer(height: 100, radius: 14);
    final s = _stats;
    return Row(children: [
      _statCard(emoji: '📅', value: s?.totalToday.toString()     ?? '—', label: 'مواعيد اليوم', sub: 'إجمالي',           subColor: _p),
      const SizedBox(width: 10),
      _statCard(emoji: '✅', value: s?.completedToday.toString() ?? '—', label: 'مكتملة',       sub: 'اليوم',            subColor: Colors.green.shade600),
      const SizedBox(width: 10),
      _statCard(emoji: '⏳', value: s?.pendingToday.toString()   ?? '—', label: 'انتظار',       sub: 'بانتظار موافقتك', subColor: Colors.orange.shade700),
      const SizedBox(width: 10),
      _statCard(emoji: '❌', value: s?.cancelledToday.toString() ?? '—', label: 'ملغية',        sub: 'اليوم',            subColor: Colors.red.shade600),
    ]);
  }

  Widget _statCard({
    required String emoji,
    required String value,
    required String label,
    required String sub,
    required Color  subColor,
  }) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text(value,
                style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1F2937))),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 10, color: const Color(0xFF6B7280)),
                textAlign: TextAlign.center),
            const SizedBox(height: 2),
            Text(sub,
                style: GoogleFonts.cairo(fontSize: 9, color: subColor),
                textAlign: TextAlign.center),
          ]),
        ),
      );

  // ── Quick Actions ─────────────────────────────────────────────
  Widget _quickActions() => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.6,
        children: [
          _actionCard(
            emoji: '📅',
            title: 'المواعيد',
            badge: (_stats?.pendingToday ?? 0) > 0
                ? '${_stats!.pendingToday} جديد'
                : null,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DoctorAppointmentsScreen())),
          ),
          _actionCard(
            emoji: '🤖',
            title: 'الذكاء الاصطناعي',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => AiDoctorAssistant())),
          ),
          _actionCard(
            emoji: '💬',
            title: 'المحادثات',
            onTap: _openChat,
          ),
          _actionCard(
            emoji: '📊',
            title: 'الإحصائيات',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => StatisticsScreen())),
          ),
          _actionCard(
            emoji: '🗓️',
            title: 'جدول العمل',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => WorkScheduleScreen())),
          ),
          _actionCard(
            emoji: '👥',
            title: 'مرضاي',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DoctorPatientsScreen())),
          ),
        ],
      );

  Widget _actionCard({
    required String       emoji,
    required String       title,
    String?               badge,
    bool                  isAiBadge = false,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(children: [
            Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 36)),
                    const SizedBox(height: 6),
                    Text(title,
                        style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1F2937))),
                  ]),
            ),
            if (badge != null)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: isAiBadge
                        ? const LinearGradient(
                            colors: [Color(0xFF3807CD), Color(0xFF3B82F6)])
                        : null,
                    color: isAiBadge ? null : const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(badge,
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
              ),
          ]),
        ),
      );

  // ── Appointments Section ──────────────────────────────────────
  Widget _appointmentsSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DoctorAppointmentsScreen())),
              child: Text('عرض الكل',
                  style: GoogleFonts.cairo(fontSize: 13, color: _p)),
            ),
            Text('مواعيد اليوم',
                style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1F2937))),
          ]),
          const SizedBox(height: 10),
          if (_apptsLoading)
            ...[1, 2].map((_) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _shimmer(height: 130, radius: 14),
                ))
          else if (_appointments.isEmpty)
            _emptyAppts()
          else
            ..._appointments.map(_apptCard),
        ],
      );

  Widget _emptyAppts() => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration:
                BoxDecoration(color: _p.withOpacity(.07), shape: BoxShape.circle),
            child: Icon(Icons.event_available_rounded,
                size: 44, color: _p.withOpacity(.5)),
          ),
          const SizedBox(height: 14),
          Text('لا توجد مواعيد اليوم',
              style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700])),
          const SizedBox(height: 6),
          Text('ستظهر هنا مواعيدك القادمة',
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[400]),
              textAlign: TextAlign.center),
        ]),
      );

  // ── Appointment Card ──────────────────────────────────────────
  Widget _apptCard(DoctorAppointment a) {
    final isUpdating = _updatingId == a.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: a.isPending
              ? Colors.orange.shade200
              : a.isConfirmed
                  ? Colors.green.shade200
                  : const Color(0xFFE5E7EB),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.04),
              blurRadius: 12,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusBadge(a.status),
              Row(children: [
                Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(a.patientName,
                          style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1F2937))),
                      const SizedBox(height: 2),
                      Text(
                        a.bookingType.toLowerCase() == 'online' ||
                                a.bookingType == '1'
                            ? '📹 أونلاين'
                            : '🏥 عيادة',
                        style:
                            GoogleFonts.cairo(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ]),
                const SizedBox(width: 10),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [a.avatarColor, a.avatarColor.withOpacity(.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(a.initial,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                  ),
                ),
              ]),
            ],
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _chip(Icons.access_time_rounded,
                a.startTime.isNotEmpty ? a.startTime : '—', Colors.grey.shade600),
            const SizedBox(width: 8),
            _chip(Icons.calendar_today_rounded,
                a.appointmentDate.isNotEmpty ? a.appointmentDate : '—', _p),
          ]),

          if (a.isPending) ...[
            const SizedBox(height: 14),
            Divider(color: Colors.grey.shade100, thickness: 1),
            const SizedBox(height: 10),
            isUpdating
                ? const Center(
                    child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            color: _p, strokeWidth: 2.5)))
                : Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmDialog(a, accept: false),
                        icon: const Icon(Icons.close_rounded,
                            size: 16, color: Color(0xFFEF4444)),
                        label: Text('رفض',
                            style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFEF4444))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFEF4444), width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmDialog(a, accept: true),
                        icon: const Icon(Icons.check_rounded,
                            size: 16, color: Colors.white),
                        label: Text('قبول',
                            style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ]),
          ],

          if (a.isConfirmed) ...[
            const SizedBox(height: 12),
            Divider(color: Colors.grey.shade100, thickness: 1),
            const SizedBox(height: 8),
            isUpdating
                ? const Center(
                    child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: _p, strokeWidth: 2.5)))
                : Row(children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => _updateStatus(a.id, 'Completed'),
                        icon: const Icon(Icons.task_alt_rounded,
                            size: 15, color: _p),
                        label: Text('تأكيد الانتهاء',
                            style: GoogleFonts.cairo(fontSize: 13, color: _p)),
                        style: TextButton.styleFrom(
                          backgroundColor: _p.withOpacity(.06),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _goToPrescription(a),
                        icon: const Icon(Icons.description_outlined,
                            size: 15, color: Color(0xFF10B981)),
                        label: Text('روشتة',
                            style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF10B981))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFF10B981), width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ]),
          ],
        ]),
      ),
    );
  }

  void _goToPrescription(DoctorAppointment a) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreatePrescriptionScreen(
          appointmentId: a.id,
          patient: PatientInfo(
            id:              '',
            name:            a.patientName,
            initial:         a.initial,
            age:             0,
            appointmentDate: '${a.appointmentDate}  •  ${a.startTime}',
          ),
        ),
      ),
    );
  }

  void _confirmDialog(DoctorAppointment a, {required bool accept}) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accept ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                accept ? Icons.check_circle_outline : Icons.cancel_outlined,
                color: accept ? Colors.green.shade600 : Colors.red.shade600,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Text(accept ? 'قبول الموعد' : 'رفض الموعد',
                style: GoogleFonts.cairo(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RichText(
                textAlign: TextAlign.right,
                text: TextSpan(
                  style: GoogleFonts.cairo(
                      fontSize: 14, color: Colors.grey[700], height: 1.6),
                  children: [
                    TextSpan(
                        text: accept ? 'هل تريد قبول موعد ' : 'هل تريد رفض موعد '),
                    TextSpan(
                      text: a.patientName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937)),
                    ),
                    TextSpan(
                        text: accept
                            ? '؟\nسيتم تأكيد الحجز.'
                            : '؟\nلا يمكن التراجع.'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (a.id.isEmpty)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(children: [
                    Icon(Icons.warning_rounded,
                        color: Colors.red.shade600, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                      'الـ Backend لا يُرجع ID — يرجى مراجعة صاحب الـ API',
                      style: GoogleFonts.cairo(
                          fontSize: 11, color: Colors.red.shade700),
                    )),
                  ]),
                )
              else
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    'ID: ${a.id.substring(0, a.id.length.clamp(0, 12))}...',
                    style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500]),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('تراجع',
                  style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[600])),
            ),
            ElevatedButton(
              onPressed: a.id.isEmpty
                  ? null
                  : () {
                      Navigator.pop(context);
                      _updateStatus(a.id, accept ? 'Confirmed' : 'Cancelled');
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    accept ? const Color(0xFF10B981) : Colors.red.shade600,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(accept ? 'نعم، قبول' : 'نعم، رفض',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom Nav ────────────────────────────────────────────────
  Widget _bottomNav() => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border:
              Border(top: BorderSide(color: Color(0xFFE5E7EB), width: 1.5)),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 65,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(icon: Icons.home_rounded,           label: 'الرئيسية',   index: 0),
                _navItem(icon: Icons.calendar_today_rounded, label: 'المواعيد',   index: 1, badge: _stats?.pendingToday),
                _navItem(icon: Icons.chat_bubble_rounded,    label: 'المحادثات',  index: 2),
                _navItem(icon: Icons.notifications_rounded,  label: 'الإشعارات',  index: 3, badge: _unreadNotifCount > 0 ? _unreadNotifCount : null),
                _navItem(icon: Icons.bar_chart_rounded,      label: 'إحصائيات',   index: 4),
              ],
            ),
          ),
        ),
      );

  Widget _navItem({
    required IconData icon,
    required String   label,
    required int      index,
    int?              badge,
  }) {
    final selected = _selectedIndex == index;
    return InkWell(
      onTap: () async {
  if (index == 0) {
    setState(() => _selectedIndex = 0);
    return;
  }

  setState(() => _selectedIndex = index);

  switch (index) {
    case 1:
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DoctorAppointmentsScreen(),
        ),
      );
      break;

    case 2:
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DoctorChatScreen(),
        ),
      );
      break;

    case 3:
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DoctorNotificationsScreen(),
        ),
      );
      break;

    case 4:
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StatisticsScreen(),
        ),
      );
      break;
  }

  if (mounted) {
    setState(() => _selectedIndex = 0);
  }
},
      child: SizedBox(
        width: 65,
        child: Stack(clipBehavior: Clip.none, children: [
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected ? _p.withOpacity(.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  size: 24,
                  color: selected ? _p : const Color(0xFF6B7280)),
            ),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 10,
                    color: selected ? _p : const Color(0xFF6B7280),
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.normal),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ]),
          if (badge != null && badge > 0)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(
                    color: Color(0xFFEF4444), shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    badge > 9 ? '9+' : badge.toString(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  // ── Small Helpers ─────────────────────────────────────────────
  Widget _statusBadge(String status) {
    final s = status.toLowerCase();
    final label = s == 'confirmed' ? 'مؤكد' : s == 'cancelled' ? 'ملغي' : s == 'completed' ? 'مكتمل' : 'قيد الانتظار';
    final bg = s == 'confirmed' ? const Color(0xFFD1FAE5) : s == 'cancelled' ? const Color(0xFFFEE2E2) : s == 'completed' ? const Color(0xFFCCFBF1) : const Color(0xFFFEF3C7);
    final fg = s == 'confirmed' ? const Color(0xFF065F46) : s == 'cancelled' ? const Color(0xFF991B1B) : s == 'completed' ? const Color(0xFF0F766E) : const Color(0xFF92400E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: GoogleFonts.cairo(
              fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
    );
  }

  Widget _chip(IconData icon, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(width: 4),
          Icon(icon, size: 12, color: color),
        ]),
      );

  Widget _shimmer({required double height, required double radius}) =>
      Container(
        height: height,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}