// lib/features/doctor/doctor_appointments_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/create_prescription_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════════
// MODEL
// ══════════════════════════════════════════════════════════════════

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
    // ✅ id: جرب كل الـ keys الممكنة
    String id = '';
    for (final key in ['id', 'Id', 'ID', 'appointmentId', 'AppointmentId',
                        'appointment_id', 'bookingId', 'BookingId', 'bookingID']) {
      final val = j[key]?.toString().trim() ?? '';
      if (val.isNotEmpty && val != 'null') { id = val; break; }
    }
    // ✅ آخر محاولة — دور على أي GUID (36 char, 5 parts)
    if (id.isEmpty) {
      for (final entry in j.entries) {
        final val = entry.value?.toString() ?? '';
        if (val.length == 36 && val.split('-').length == 5) { id = val; break; }
      }
    }

    // ✅ status
    String statusStr = 'Pending';
    final rawStatus = j['status'] ?? j['Status'];
    if (rawStatus is int) {
      const s = ['Pending', 'Confirmed', 'Cancelled', 'Completed'];
      statusStr = rawStatus >= 0 && rawStatus < s.length ? s[rawStatus] : 'Pending';
    } else if (rawStatus != null) {
      statusStr = rawStatus.toString();
    }

    // ✅ bookingType
    String typeStr = 'clinic';
    final rawType = j['bookingType'] ?? j['type'] ?? j['BookingType'] ?? j['Type'];
    if (rawType is int) {
      typeStr = rawType == 1 ? 'online' : 'clinic';
    } else if (rawType != null) {
      typeStr = rawType.toString();
    }

    // ✅ date
    String dateStr = '';
    final rawDate = j['appointmentDate'] ?? j['AppointmentDate'] ?? j['date'] ?? j['Date'] ?? j['startTime'] ?? j['StartTime'];
    if (rawDate != null) {
      final raw = rawDate.toString();
      dateStr = raw.contains('T') ? raw.split('T').first : raw;
    }

    // ✅ startTime
    String timeStr = '';
    final rawTime = j['startTime'] ?? j['StartTime'];
    if (rawTime is String) {
      if (rawTime.contains('T')) {
        final parts = rawTime.split('T');
        if (parts.length > 1) {
          final tp = parts[1].split(':');
          if (tp.length >= 2) timeStr = '${tp[0]}:${tp[1]}';
        }
      } else { timeStr = rawTime; }
    } else if (rawTime is Map) {
      final h = rawTime['hour'] ?? rawTime['Hour'] ?? 0;
      final m = rawTime['minute'] ?? rawTime['Minute'] ?? 0;
      timeStr = '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}';
    }

    debugPrint('APPT: id=$id | status=$statusStr | date=$dateStr');

    return DoctorAppointment(
      id: id,
      patientName: (j['patientName'] ?? j['PatientName'] ?? j['patient'] ?? '').toString(),
      appointmentDate: dateStr,
      startTime: timeStr,
      status: statusStr,
      bookingType: typeStr,
    );
  }

  bool get isPending   => status.toLowerCase() == 'pending';
  bool get isConfirmed => status.toLowerCase() == 'confirmed';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  Color get avatarColor {
    const colors = [Color(0xFF6366F1), Color(0xFFF59E0B), Color(0xFF10B981),
                    Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF0165FB)];
    return colors[patientName.hashCode.abs() % colors.length];
  }

  String get initial => patientName.isNotEmpty ? patientName[0] : '?';
}

// ══════════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════════

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({Key? key}) : super(key: key);

  @override
  State<DoctorAppointmentsScreen> createState() => _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  static const Color _p = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);

  late TabController _tabCtrl;
  List<DoctorAppointment> _all = [];
  bool _loading = true;
  String? _updatingId;

  static const _tabs = ['الكل', 'قيد الانتظار', 'مؤكدة', 'مكتملة', 'ملغية'];
  static const _statusMap = {
    'الكل': null, 'قيد الانتظار': 'pending', 'مؤكدة': 'confirmed',
    'مكتملة': 'completed', 'ملغية': 'cancelled',
  };

  final _searchCtrl = TextEditingController();
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); _searchCtrl.dispose(); super.dispose(); }

  Dio _dio() => Dio(BaseOptions(baseUrl: 'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 15)));

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token') ?? p.getString('access_token') ?? p.getString('doctor_access_token');
  }

  // ════════════════════════════════════════════════════════════════
  // ✅ _load: MyAppointments + history merge
  // history بيرجع id صح | MyAppointments بيرجع id=null
  // نعمل merge: نأخذ بيانات MyAppointments ونكمّل الـ id من history
  // ════════════════════════════════════════════════════════════════
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final token = await _token();
      if (token == null) { setState(() => _loading = false); return; }

      final opts = Options(
        headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
        validateStatus: (s) => s != null && s < 600,
      );

      // ── 1) جيب MyAppointments (الـ active + pending) ─────
      final resp = await _dio().get('/api/Doctor/MyAppointments', options: opts);
      debugPrint('MyAppointments [${resp.statusCode}]');

      List<DoctorAppointment> appointments = [];
      if (resp.statusCode == 200) {
        final raw = resp.data;
        final list = (raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['items'] ?? []) : [])) as List;
        appointments = list.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
        debugPrint('MyAppointments: ${appointments.length} items | hasIds=${appointments.any((a) => a.id.isNotEmpty)}');
      }

      // ── 2) جيب history (بيرجع id صح دايماً) ─────────────
      List<DoctorAppointment> historyAppts = [];
      try {
        final hResp = await _dio().get('/api/Doctor/history', options: opts);
        debugPrint('history [${hResp.statusCode}]');
        if (hResp.statusCode == 200) {
          final hRaw = hResp.data;
          final hList = (hRaw is List ? hRaw : (hRaw is Map ? (hRaw['data'] ?? hRaw['items'] ?? []) : [])) as List;
          historyAppts = hList.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
          debugPrint('history: ${historyAppts.length} items | hasIds=${historyAppts.any((a) => a.id.isNotEmpty)}');
        }
      } catch (e) { debugPrint('history error: $e'); }

      // ── 3) Merge: خد الـ IDs من history وطابقها مع MyAppointments
      // الـ match بيكون على (patientName + appointmentDate + startTime)
      final List<DoctorAppointment> merged = [];

      for (final appt in appointments) {
        if (appt.id.isNotEmpty) {
          merged.add(appt); // عنده ID أصلاً
        } else {
          // دور على نظيره في history
          final match = historyAppts.where((h) =>
            h.patientName == appt.patientName &&
            h.appointmentDate == appt.appointmentDate &&
            h.id.isNotEmpty
          ).firstOrNull;

          if (match != null) {
            // استخدم الـ ID من history
            merged.add(DoctorAppointment(
              id: match.id,
              patientName: appt.patientName,
              appointmentDate: appt.appointmentDate,
              startTime: appt.startTime,
              status: appt.status,
              bookingType: appt.bookingType,
            ));
            debugPrint('✅ Merged id=${match.id} for ${appt.patientName}');
          } else {
            merged.add(appt); // مش لاقي match، خليه زي ما هو
          }
        }
      }

      // ── 4) لو MyAppointments فاضي، خد من history مباشرة ──
      final result = merged.isNotEmpty ? merged : historyAppts;

      setState(() { _all = result; });
      debugPrint('Final: ${_all.length} | withId=${_all.where((a) => a.id.isNotEmpty).length}');
      for (final a in _all) {
        debugPrint('  id="${a.id}" name="${a.patientName}" status="${a.status}"');
      }
    } catch (e) {
      debugPrint('_load error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ════════════════════════════════════════════════════════════════
  // ✅ _updateStatus: JSON body ثم query params
  // newStatus: Pending | Completed | Cancelled | Confirmed
  // ════════════════════════════════════════════════════════════════
  Future<void> _updateStatus(String id, String newStatus) async {
    if (id.isEmpty) { _snack('رقم الحجز غير موجود', err: true); return; }
    setState(() => _updatingId = id);
    try {
      final token = await _token();
      if (token == null) { _snack('يجب تسجيل الدخول', err: true); return; }

      debugPrint('📤 UpdateStatus: id=$id newStatus=$newStatus');

      // محاولة 1: JSON body
      var resp = await _dio().put('/api/Appointment/UpdateStatus',
          data: {'appointmentId': id, 'newStatus': newStatus},
          options: Options(headers: {'accept': 'text/plain', 'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
              validateStatus: (s) => s != null && s < 600));
      debugPrint('UpdateStatus #1: ${resp.statusCode} | ${resp.data}');

      // محاولة 2: query params
      if (resp.statusCode != 200) {
        resp = await _dio().put('/api/Appointment/UpdateStatus',
            queryParameters: {'appointmentId': id, 'newStatus': newStatus},
            options: Options(headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
                validateStatus: (s) => s != null && s < 600));
        debugPrint('UpdateStatus #2: ${resp.statusCode} | ${resp.data}');
      }

      if (!mounted) return;
      if (resp.statusCode == 200) {
        _snack(newStatus == 'Confirmed' ? 'تم قبول الموعد ✅' : newStatus == 'Cancelled' ? 'تم رفض الموعد' : 'تم تحديث الموعد');
        await _load();
      } else {
        _snack(_errDetail(resp.data, resp.statusCode), err: true);
      }
    } catch (e) {
      debugPrint('UpdateStatus error: $e');
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  String _errDetail(dynamic d, int? s) {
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
          Icon(err ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(msg, style: GoogleFonts.cairo(color: Colors.white))),
        ]),
        backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  List<DoctorAppointment> get _filtered {
    final sf = _statusMap[_tabs[_tabCtrl.index]];
    final q = _searchCtrl.text.trim().toLowerCase();
    return _all.where((a) {
      final ms = sf == null || a.status.toLowerCase() == sf;
      final mq = q.isEmpty || a.patientName.toLowerCase().contains(q) || a.appointmentDate.toLowerCase().contains(q);
      return ms && mq;
    }).toList();
  }

  int _tabCount(String tab) {
    final s = _statusMap[tab];
    if (s == null) return _all.length;
    return _all.where((a) => a.status.toLowerCase() == s).length;
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: _buildAppBar(),
          body: Column(children: [
            _tabBar(),
            if (_searching) _searchBar(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: _p))
                  : RefreshIndicator(color: _p, onRefresh: _load,
                      child: _filtered.isEmpty
                          ? _emptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
                              itemCount: _filtered.length,
                              itemBuilder: (_, i) => _appointmentCard(_filtered[i]),
                            )),
            ),
          ]),
        ),
      );

  AppBar _buildAppBar() => AppBar(
        backgroundColor: _p, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('المواعيد', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          Text('${_all.length} موعد', style: GoogleFonts.cairo(fontSize: 11, color: Colors.white.withOpacity(.8))),
        ]),
        actions: [
          IconButton(icon: Icon(_searching ? Icons.search_off_rounded : Icons.search_rounded, color: Colors.white),
              onPressed: () => setState(() { _searching = !_searching; if (!_searching) _searchCtrl.clear(); })),
          IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white), onPressed: _load),
        ],
      );

  Widget _tabBar() => Container(
        color: Colors.white,
        child: TabBar(
          controller: _tabCtrl, isScrollable: true,
          labelColor: _p, unselectedLabelColor: Colors.grey[600],
          indicatorColor: _p, indicatorWeight: 2.5,
          labelStyle: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 13),
          tabs: _tabs.map((t) {
            final count = _tabCount(t);
            return Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(t),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: _tabCtrl.index == _tabs.indexOf(t) ? _p : Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
                    child: Text(count.toString(), style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold,
                        color: _tabCtrl.index == _tabs.indexOf(t) ? Colors.white : Colors.grey[600]))),
              ],
            ]));
          }).toList(),
        ),
      );

  Widget _searchBar() => Container(
        color: Colors.white, padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: TextField(controller: _searchCtrl, onChanged: (_) => setState(() {}),
          style: GoogleFonts.cairo(fontSize: 14),
          decoration: InputDecoration(hintText: 'ابحث باسم المريض أو التاريخ...',
              hintStyle: GoogleFonts.cairo(color: Colors.grey[400], fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: _p, size: 20),
              filled: true, fillColor: const Color(0xFFF5F8FF),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _p.withOpacity(.2), width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _p, width: 2))),
        ),
      );

  Widget _emptyState() => ListView(children: [
        SizedBox(height: MediaQuery.of(context).size.height * .5,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: _p.withOpacity(.07), shape: BoxShape.circle),
                child: Icon(Icons.calendar_today_rounded, size: 50, color: _p.withOpacity(.4))),
            const SizedBox(height: 16),
            Text('لا توجد مواعيد', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.grey[600])),
            const SizedBox(height: 6),
            Text('اسحب للأسفل لتحديث القائمة', style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[400])),
          ]),
        ),
      ]);

  Widget _appointmentCard(DoctorAppointment a) {
    final isUpdating = _updatingId == a.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: a.isPending ? Colors.orange.shade200 : a.isConfirmed ? Colors.green.shade200 : Colors.grey.shade200, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 14, offset: const Offset(0, 3))]),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _statusBadge(a.status),
            Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(a.patientName, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
                const SizedBox(height: 2),
                Text(a.bookingType.toLowerCase() == 'online' || a.bookingType == '1' ? 'اونلاين' : 'عيادة',
                    style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[500])),
              ]),
              const SizedBox(width: 12),
              Container(width: 44, height: 44,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [a.avatarColor, a.avatarColor.withOpacity(.7)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Center(child: Text(a.initial, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)))),
            ]),
          ]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _chip(Icons.access_time_rounded, a.startTime.isNotEmpty ? a.startTime : '—', Colors.grey.shade600),
            const SizedBox(width: 8),
            _chip(Icons.calendar_today_rounded, a.appointmentDate.isNotEmpty ? a.appointmentDate : '—', _p),
          ]),
          if (a.isPending || a.isConfirmed) ...[
            const SizedBox(height: 14),
            Divider(color: Colors.grey.shade100, thickness: 1),
            const SizedBox(height: 10),
            isUpdating
                ? const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 8),
                    child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: _p, strokeWidth: 2.5))))
                : _actionButtons(a),
          ],
        ]),
      ),
    );
  }

  Widget _actionButtons(DoctorAppointment a) {
    if (a.isPending) {
      return Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _confirmDialog(a, accept: false),
            icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFEF4444)),
            label: Text('رفض', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFEF4444))),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(flex: 2,
          child: ElevatedButton.icon(
            onPressed: () => _confirmDialog(a, accept: true),
            icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
            label: Text('قبول الموعد', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
      ]);
    }
    if (a.isConfirmed) {
      return Row(children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _updateStatus(a.id, 'Completed'),
            icon: const Icon(Icons.task_alt_rounded, size: 16, color: Colors.white),
            label: Text('تأكيد الانتهاء', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: _p, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 11)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _goToPrescription(a),
            icon: const Icon(Icons.description_outlined, size: 16, color: _p),
            label: Text('روشتة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: _p)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: _p, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 11)),
          ),
        ),
      ]);
    }
    return const SizedBox.shrink();
  }

  void _goToPrescription(DoctorAppointment a) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CreatePrescriptionScreen(
      appointmentId: a.id,
      patient: PatientInfo(id: '', name: a.patientName, initial: a.initial, age: 0,
          appointmentDate: '${a.appointmentDate}  -  ${a.startTime}'),
    )));
  }

  void _confirmDialog(DoctorAppointment a, {required bool accept}) {
    showDialog(context: context, builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: accept ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
              child: Icon(accept ? Icons.check_circle_outline : Icons.cancel_outlined,
                  color: accept ? Colors.green.shade600 : Colors.red.shade600, size: 22)),
          const SizedBox(width: 10),
          Text(accept ? 'قبول الموعد' : 'رفض الموعد', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(accept ? 'هل تريد قبول موعد ${a.patientName}؟\nسيتم تأكيد الحجز.'
                      : 'هل تريد رفض موعد ${a.patientName}؟\nلا يمكن التراجع.',
              style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[700], height: 1.6)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: a.id.isEmpty ? Colors.red.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: a.id.isEmpty
                ? Row(children: [
                    Icon(Icons.warning_rounded, color: Colors.red.shade600, size: 16),
                    const SizedBox(width: 6),
                    Expanded(child: Text(
                      'الـ Backend لا يُرجع ID — يرجى مراجعة صاحب الـ API',
                      style: GoogleFonts.cairo(fontSize: 11, color: Colors.red.shade700),
                    )),
                  ])
                : Text('ID: ${a.id.substring(0, a.id.length.clamp(0, 12))}...',
                    style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500])),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text('تراجع', style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600]))),
          ElevatedButton(
            onPressed: a.id.isEmpty ? null : () {
              Navigator.pop(context);
              _updateStatus(a.id, accept ? 'Confirmed' : 'Cancelled');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: accept ? const Color(0xFF10B981) : Colors.red.shade600,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(accept ? 'نعم، قبول' : 'نعم، رفض',
                style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    ));
  }

  Widget _statusBadge(String status) {
    final s = status.toLowerCase();
    final label = s == 'confirmed' ? 'مؤكد' : s == 'cancelled' ? 'ملغي' : s == 'completed' ? 'مكتمل' : 'قيد الانتظار';
    final bg = s == 'confirmed' ? const Color(0xFFD1FAE5) : s == 'cancelled' ? const Color(0xFFFEE2E2) : s == 'completed' ? const Color(0xFFCCFBF1) : const Color(0xFFFEF3C7);
    final fg = s == 'confirmed' ? const Color(0xFF065F46) : s == 'cancelled' ? const Color(0xFF991B1B) : s == 'completed' ? const Color(0xFF0F766E) : const Color(0xFF92400E);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: fg)));
  }

  Widget _chip(IconData icon, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withOpacity(.08), borderRadius: BorderRadius.circular(9)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(width: 4), Icon(icon, size: 13, color: color),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// HOME WIDGET
// ══════════════════════════════════════════════════════════════════

class DoctorPendingAppointmentsWidget extends StatefulWidget {
  const DoctorPendingAppointmentsWidget({Key? key}) : super(key: key);
  @override
  State<DoctorPendingAppointmentsWidget> createState() => _DoctorPendingWidgetState();
}

class _DoctorPendingWidgetState extends State<DoctorPendingAppointmentsWidget> {
  static const Color _p = Color(0xFF0165FB);
  List<DoctorAppointment> _pending = [];
  bool _loading = true;
  String? _updatingId;

  @override
  void initState() { super.initState(); _load(); }

  Dio _dio() => Dio(BaseOptions(baseUrl: 'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 15)));

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token') ?? p.getString('access_token') ?? p.getString('doctor_access_token');
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final token = await _token();
      if (token == null) return;
      final opts = Options(
        headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
        validateStatus: (s) => s != null && s < 600,
      );

      // ── MyAppointments ───────────────────────────────────
      List<DoctorAppointment> appointments = [];
      final resp = await _dio().get('/api/Doctor/MyAppointments', options: opts);
      if (resp.statusCode == 200) {
        final raw = resp.data;
        final list = (raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['items'] ?? []) : [])) as List;
        appointments = list.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
      }

      // ── history (IDs صح) ─────────────────────────────────
      List<DoctorAppointment> histAppts = [];
      try {
        final hResp = await _dio().get('/api/Doctor/history', options: opts);
        if (hResp.statusCode == 200) {
          final hRaw = hResp.data;
          final hList = (hRaw is List ? hRaw : (hRaw is Map ? (hRaw['data'] ?? hRaw['items'] ?? []) : [])) as List;
          histAppts = hList.whereType<Map<String, dynamic>>().map(DoctorAppointment.fromJson).toList();
        }
      } catch (_) {}

      // ── Merge ────────────────────────────────────────────
      final List<DoctorAppointment> merged = [];
      for (final appt in appointments) {
        if (appt.id.isNotEmpty) {
          merged.add(appt);
        } else {
          final match = histAppts.where((h) =>
            h.patientName == appt.patientName &&
            h.appointmentDate == appt.appointmentDate &&
            h.id.isNotEmpty
          ).firstOrNull;
          merged.add(match != null ? DoctorAppointment(
            id: match.id, patientName: appt.patientName,
            appointmentDate: appt.appointmentDate, startTime: appt.startTime,
            status: appt.status, bookingType: appt.bookingType,
          ) : appt);
        }
      }

      final all = merged.isNotEmpty ? merged : histAppts;
      setState(() { _pending = all.where((a) => a.isPending).toList(); });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    if (id.isEmpty) return;
    setState(() => _updatingId = id);
    try {
      final token = await _token();
      if (token == null) return;

      Response resp = await _dio().put('/api/Appointment/UpdateStatus',
          data: {'appointmentId': id, 'newStatus': newStatus},
          options: Options(headers: {'accept': 'text/plain', 'Content-Type': 'application/json', 'Authorization': 'Bearer $token'}, validateStatus: (s) => s != null && s < 600));

      if (resp.statusCode != 200) {
        resp = await _dio().put('/api/Appointment/UpdateStatus',
            queryParameters: {'appointmentId': id, 'newStatus': newStatus},
            options: Options(headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'}, validateStatus: (s) => s != null && s < 600));
      }

      if (resp.statusCode == 200) {
        _snack(newStatus == 'Confirmed' ? 'تم قبول الموعد ✅' : 'تم رفض الموعد');
        await _load();
      } else {
        _snack('فشل: ${resp.data}', err: true);
      }
    } catch (_) { _snack('خطأ في الاتصال', err: true); }
    finally { if (mounted) setState(() => _updatingId = null); }
  }

  void _snack(String msg, {bool err = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg, style: GoogleFonts.cairo(color: Colors.white)),
        backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: _p)));

    if (_pending.isEmpty) {
      return Container(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 10, offset: const Offset(0, 3))]),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.check_circle_outline_rounded, color: Colors.green.shade400, size: 20),
            const SizedBox(width: 8),
            Text('لا توجد مواعيد قيد الانتظار', style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[600])),
          ]));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DoctorAppointmentsScreen())).then((_) => _load()),
            child: Text('عرض الكل', style: GoogleFonts.cairo(fontSize: 13, color: _p, fontWeight: FontWeight.w600)),
          ),
          Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.orange.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
                child: Text('${_pending.length} طلب', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange.shade700))),
            const SizedBox(width: 8),
            Text('مواعيد قيد الانتظار', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
          ]),
        ]),
      ),
      ..._pending.map((a) => _pendingCard(a)),
    ]);
  }

  Widget _pendingCard(DoctorAppointment a) {
    final isUpdating = _updatingId == a.id;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.shade200, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 10, offset: const Offset(0, 3))]),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(Icons.access_time_rounded, size: 12, color: Colors.grey[500]), const SizedBox(width: 4),
                Text(a.startTime, style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600]))]),
            const SizedBox(height: 2),
            Row(children: [Icon(Icons.calendar_today_rounded, size: 12, color: _p), const SizedBox(width: 4),
                Text(a.appointmentDate, style: GoogleFonts.cairo(fontSize: 12, color: _p, fontWeight: FontWeight.w600))]),
          ]),
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(a.patientName, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
              Text(a.bookingType.toLowerCase() == 'online' || a.bookingType == '1' ? 'اونلاين' : 'عيادة',
                  style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500])),
            ]),
            const SizedBox(width: 10),
            Container(width: 38, height: 38,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [a.avatarColor, a.avatarColor.withOpacity(.7)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                child: Center(child: Text(a.initial, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)))),
          ]),
        ]),
        const SizedBox(height: 12),
        isUpdating
            ? const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: _p, strokeWidth: 2.5)))
            : Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: a.id.isEmpty ? null : () => _updateStatus(a.id, 'Cancelled'),
                  style: OutlinedButton.styleFrom(side: BorderSide(color: a.id.isEmpty ? Colors.grey.shade300 : Colors.red.shade300, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 10)),
                  child: Text('رفض', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold,
                      color: a.id.isEmpty ? Colors.grey : Colors.red.shade600)),
                )),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: ElevatedButton(
                  onPressed: a.id.isEmpty ? null : () => _updateStatus(a.id, 'Confirmed'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: a.id.isEmpty ? Colors.grey : const Color(0xFF10B981), elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 10)),
                  child: Text('قبول الموعد', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                )),
              ]),
      ]),
    );
  }
}