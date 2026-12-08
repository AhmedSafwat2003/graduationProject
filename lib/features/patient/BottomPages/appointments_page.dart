// lib/features/patient/BodyPatient/Appointments/appointments_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';

import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/doctor_profile_page.dart';
import 'package:graduation_project/features/patient/BottomPages/chats_page.dart';

// ════════════════════════════════════════════════════════════════
//  COLORS
// ════════════════════════════════════════════════════════════════
const _kBlue     = Color(0xFF0165FB);
const _kBlueDark = Color(0xFF0046B8);
const _kBg       = Color(0xFFF4F8FF);
const _kBase     = 'https://medix.runasp.net';

// ════════════════════════════════════════════════════════════════
//  MODELS
// ════════════════════════════════════════════════════════════════
class AppointmentModel {
  final String date, startTime, status, paymentStatus, doctorName;
  final String? doctorId;
  AppointmentModel.fromJson(Map<String, dynamic> j)
      : date          = j['date']?.toString() ?? '',
        startTime     = _pt(j['startTime']),
        status        = j['status']?.toString() ?? '',
        paymentStatus = j['paymentStatus']?.toString() ?? '',
        doctorName    = (j['doctorName'] ?? '').toString().replaceAll('_', ' '),
        doctorId      = j['doctorId']?.toString() ?? j['doctorID']?.toString();

  static String _pt(dynamic t) {
    if (t == null) return '';
    if (t is String) return t;
    if (t is Map) {
      return '${(t['hour'] ?? 0).toString().padLeft(2, '0')}:'
          '${(t['minute'] ?? 0).toString().padLeft(2, '0')}';
    }
    return '';
  }
}

class PharmacyOrderModel {
  final String orderId, status, pharmacyName;
  final String? paymentStatus, pharmacyUserId;
  final num totalAmount;
  PharmacyOrderModel.fromJson(Map<String, dynamic> j)
      : orderId        = j['orderId']?.toString() ?? '',
        status         = j['status']?.toString() ?? '',
        pharmacyName   = j['pharmacyName']?.toString() ?? '',
        paymentStatus  = j['paymentStatus']?.toString(),
        pharmacyUserId = j['pharmacyUserId']?.toString() ?? j['pharmacyId']?.toString(),
        totalAmount    = (j['totalAmount'] as num?) ?? 0;
}

class NurseBookingModel {
  final String id, nurseId, status, city, governorate, requestDate;
  final String? addressNote, bookDetails, nurseName;
  NurseBookingModel.fromJson(Map<String, dynamic> j)
      : id          = j['id']?.toString() ?? '',
        nurseId     = (j['nurseId']?.toString() ??
                       j['NurseId']?.toString() ??
                       j['nurseID']?.toString() ??
                       '').trim(),
        status      = j['status']?.toString() ?? '',
        city        = j['city']?.toString() ?? '',
        governorate = j['governorate']?.toString() ?? '',
        requestDate = j['requestDate']?.toString() ?? '',
        addressNote = j['addressNote']?.toString(),
        bookDetails = j['bookDetails']?.toString(),
        nurseName   = j['nurseName']?.toString() ??
                      j['NurseName']?.toString();
}

class MyDoctorModel {
  final String doctorId, doctorName, specialization;
  final String? doctorImg;
  final int appointmentCount;
  MyDoctorModel.fromJson(Map<String, dynamic> j)
      : doctorId        = j['doctorID']?.toString() ?? '',
        doctorName      = (j['doctorName'] ?? '').toString().replaceAll('_', ' '),
        specialization  = j['doctorSpecilization']?.toString() ?? '',
        doctorImg       = j['doctorImg']?.toString(),
        appointmentCount= (j['appoinmentCount'] as num?)?.toInt() ?? 0;
}

// ════════════════════════════════════════════════════════════════
//  API SERVICE
// ════════════════════════════════════════════════════════════════
class _Api {
  static Dio _dio(String token) => Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        validateStatus: (s) => s != null && s < 600,
        headers: {'Authorization': 'Bearer $token', 'accept': '*/*'},
      ));

  static Future<String> _tok() async =>
      await LoginPatientApiService.getAccessToken() ?? '';

  static Future<List<AppointmentModel>> appointments() async {
    try {
      final r = await _dio(await _tok()).get('$_kBase/api/Patient/Appoinments');
      if (r.statusCode == 200 && r.data is List)
        return (r.data as List).map((e) => AppointmentModel.fromJson(e)).toList();
    } catch (_) {}
    return [];
  }

  static Future<List<PharmacyOrderModel>> orders() async {
    try {
      final r = await _dio(await _tok()).get('$_kBase/api/Patient/GetPatientOrders');
      if (r.statusCode == 200 && r.data is List)
        return (r.data as List).map((e) => PharmacyOrderModel.fromJson(e)).toList();
    } catch (_) {}
    return [];
  }

  static Future<List<NurseBookingModel>> nurseBookings() async {
    try {
      final r = await _dio(await _tok())
          .get('$_kBase/api/Patient/Get-patient-bookings-Nurse');
      if (r.statusCode == 200 && r.data is List)
        return (r.data as List).map((e) => NurseBookingModel.fromJson(e)).toList();
    } catch (_) {}
    return [];
  }

  static Future<List<MyDoctorModel>> myDoctors() async {
    try {
      final r = await _dio(await _tok()).get('$_kBase/api/Patient/MyDoctors');
      if (r.statusCode == 200 && r.data is List) {
        final seen = <String>{};
        final out  = <MyDoctorModel>[];
        for (final e in (r.data as List)) {
          final m = MyDoctorModel.fromJson(e);
          if (seen.add(m.doctorId)) out.add(m);
        }
        return out;
      }
    } catch (_) {}
    return [];
  }

  static Future<String?> createOrGetConversation(String targetUserId) async {
    try {
      final token = await _tok();
      final r = await _dio(token).post('$_kBase/api/Chat/conversation/$targetUserId');
      if (r.statusCode == 200 && r.data is Map) {
        return r.data['conversationId']?.toString();
      }
    } catch (_) {}
    return null;
  }
}

// ════════════════════════════════════════════════════════════════
//  HELPER — ID صالح = موجود + مش "null" + فيه "-" (GUID)
// ════════════════════════════════════════════════════════════════
bool _isValidId(String? id) =>
    id != null && id.isNotEmpty && id != 'null' && id.contains('-');

// ════════════════════════════════════════════════════════════════
//  HELPER: فتح شاشة الشات
//  — لو ID صالح: يفتح ChatRoomPage مباشرة
//  — لو مفيش ID: يفتح ChatsPage (قائمة المحادثات)
// ════════════════════════════════════════════════════════════════
Future<void> _openChat(
  BuildContext context, {
  required String? targetId,
  required String targetName,
  String? targetImg,
  String otherPartyType = '',
  required int tabIndex,
  required TabController tabController,
}) async {
  // انتقل للتاب المناسب أولاً
  tabController.animateTo(tabIndex);

  if (!_isValidId(targetId)) {
    // مفيش ID — افتح قائمة المحادثات
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatsPage()),
    );
    return;
  }

  // في ID — اعمل conversation وافتح ChatRoomPage
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator(color: _kBlue)),
  );

  final convId = await _Api.createOrGetConversation(targetId!);

  if (!context.mounted) return;
  Navigator.pop(context); // أغلق اللودر

  if (convId == null || convId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('تعذّر فتح المحادثة', style: GoogleFonts.cairo()),
      backgroundColor: Colors.red,
    ));
    return;
  }

  final conv = ConversationModel(
    conversationId: convId,
    otherPartyName: targetName,
    otherPartyImage: targetImg,
    otherPartyType: otherPartyType,
    unreadCount: 0,
  );

  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ChatRoomPage(conversation: conv)),
  );
}

// ════════════════════════════════════════════════════════════════
//  MAIN PAGE
// ════════════════════════════════════════════════════════════════
class AppointmentsPage extends StatefulWidget {
  const AppointmentsPage({super.key});

  @override
  State<AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends State<AppointmentsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  List<AppointmentModel>   _appointments = [];
  List<PharmacyOrderModel> _orders       = [];
  List<NurseBookingModel>  _nurseBooks   = [];
  List<MyDoctorModel>      _myDoctors    = [];
  bool _loading = true;

  static const int _tabAll      = 0;
  static const int _tabDoctors  = 1;
  static const int _tabPharmacy = 2;
  static const int _tabNurse    = 3;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      _Api.appointments(),
      _Api.orders(),
      _Api.nurseBookings(),
      _Api.myDoctors(),
    ]);
    if (!mounted) return;
    setState(() {
      _appointments = res[0] as List<AppointmentModel>;
      _orders       = res[1] as List<PharmacyOrderModel>;
      _nurseBooks   = res[2] as List<NurseBookingModel>;
      _myDoctors    = res[3] as List<MyDoctorModel>;
      _loading      = false;
    });
  }

  // ── status helpers ──────────────────────────────────────────
  Color _sc(String s) {
    switch (s.toLowerCase()) {
      case 'completed': return const Color(0xFF4CAF50);
      case 'confirmed': return _kBlue;
      case 'cancelled': return const Color(0xFFE53935);
      default:          return const Color(0xFFFB8C00);
    }
  }

  String _sa(String s) {
    switch (s.toLowerCase()) {
      case 'completed': return 'مكتمل';
      case 'confirmed': return 'مؤكد';
      case 'cancelled': return 'ملغي';
      case 'pending':   return 'قيد الانتظار';
      default:          return s;
    }
  }

  String _pa(String s) {
    switch (s.toLowerCase()) {
      case 'confirmed':    return 'مؤكد';
      case 'notconfirmed': return 'غير مؤكد';
      case 'paid':         return 'مدفوع';
      default:             return s;
    }
  }

  // ════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              if (!_loading && _myDoctors.isNotEmpty) _buildMyDoctors(),
              _buildTabBar(),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: _kBlue))
                    : TabBarView(
                        controller: _tab,
                        children: [
                          _allTab(),
                          _appointmentsTab(),
                          _ordersTab(),
                          _nurseTab(),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kBlueDark, _kBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const Spacer(),
          Text('حجوزاتي',
              style: GoogleFonts.cairo(
                  fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const Spacer(),
          GestureDetector(
            onTap: _load,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── My Doctors ──────────────────────────────────────────────
  Widget _buildMyDoctors() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Row(children: [
            Text('← اسحب للتصفح',
                style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey.shade400)),
            const Spacer(),
            const Icon(Icons.favorite_rounded, color: _kBlue, size: 14),
            const SizedBox(width: 5),
            Text('دكاترتي',
                style: GoogleFonts.cairo(
                    fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
          ]),
        ),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            itemCount: _myDoctors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _myDoctorChip(_myDoctors[i]),
          ),
        ),
        Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ],
    );
  }

  Widget _myDoctorChip(MyDoctorModel d) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => DoctorProfilePage(doctorId: d.doctorId))),
      child: Container(
        width: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6)],
          border: Border.all(color: _kBlue.withOpacity(0.15)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFE8F0FE),
              backgroundImage: (d.doctorImg != null && d.doctorImg!.isNotEmpty)
                  ? NetworkImage(d.doctorImg!) : null,
              child: (d.doctorImg == null || d.doctorImg!.isEmpty)
                  ? Text(d.doctorName.isNotEmpty ? d.doctorName[0].toUpperCase() : '؟',
                      style: GoogleFonts.cairo(
                          color: _kBlue, fontWeight: FontWeight.bold, fontSize: 15))
                  : null,
            ),
            const SizedBox(height: 4),
            Text(d.doctorName.split(' ').first,
                style: GoogleFonts.cairo(
                    fontSize: 10, color: Colors.black87, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                  color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: Text('${d.appointmentCount} حجز',
                  style: GoogleFonts.cairo(
                      fontSize: 8, color: _kBlue, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab Bar ─────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: TabBar(
        controller: _tab,
        labelStyle: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold),
        unselectedLabelStyle: GoogleFonts.cairo(fontSize: 10),
        labelColor:           _kBlue,
        unselectedLabelColor: Colors.grey.shade400,
        indicator: BoxDecoration(
          color: _kBlue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kBlue.withOpacity(0.3)),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(icon: Icon(Icons.grid_view_rounded, size: 16),           text: 'الكل'),
          Tab(icon: Icon(Icons.medical_services_rounded, size: 16),    text: 'دكاترة'),
          Tab(icon: Icon(Icons.local_pharmacy_rounded, size: 16),      text: 'صيدليات'),
          Tab(icon: Icon(Icons.medical_information_rounded, size: 16), text: 'تمريض'),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  ALL TAB
  // ════════════════════════════════════════════════════════════
  Widget _allTab() {
    if (_appointments.isEmpty && _orders.isEmpty && _nurseBooks.isEmpty)
      return _empty('لا توجد حجوزات حتى الآن');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        if (_appointments.isNotEmpty) ...[
          _secHeader('مواعيد الدكاترة', Icons.medical_services_rounded,
              _appointments.length, _tabDoctors),
          ..._appointments.take(3).map(_apptCard),
          if (_appointments.length > 3) _seeMore(() => _tab.animateTo(_tabDoctors)),
          const SizedBox(height: 14),
        ],
        if (_orders.isNotEmpty) ...[
          _secHeader('طلبات الصيدليات', Icons.local_pharmacy_rounded,
              _orders.length, _tabPharmacy),
          ..._orders.take(3).map(_orderCard),
          if (_orders.length > 3) _seeMore(() => _tab.animateTo(_tabPharmacy)),
          const SizedBox(height: 14),
        ],
        if (_nurseBooks.isNotEmpty) ...[
          _secHeader('حجوزات التمريض', Icons.medical_information_rounded,
              _nurseBooks.length, _tabNurse),
          ..._nurseBooks.take(3).map(_nurseCard),
          if (_nurseBooks.length > 3) _seeMore(() => _tab.animateTo(_tabNurse)),
        ],
      ],
    );
  }

  Widget _secHeader(String title, IconData icon, int count, int tabIdx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        GestureDetector(
          onTap: () => _tab.animateTo(tabIdx),
          child: Row(children: [
            const Icon(Icons.arrow_back_ios_rounded, color: _kBlue, size: 11),
            const SizedBox(width: 3),
            Text('عرض الكل', style: GoogleFonts.cairo(fontSize: 11, color: _kBlue)),
          ]),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
              color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
          child: Text('$count',
              style: GoogleFonts.cairo(
                  fontSize: 11, color: _kBlue, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 6),
        Text(title,
            style: GoogleFonts.cairo(
                fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(width: 6),
        Icon(icon, color: _kBlue, size: 16),
      ]),
    );
  }

  Widget _seeMore(VoidCallback onTap) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onTap,
          child: Text('عرض الكل',
              style: GoogleFonts.cairo(fontSize: 12, color: _kBlue)),
        ),
      );

  // ════════════════════════════════════════════════════════════
  //  APPOINTMENTS TAB  (دكاترة)
  // ════════════════════════════════════════════════════════════
  Widget _appointmentsTab() {
    if (_appointments.isEmpty) return _empty('لا توجد مواعيد مع دكاترة');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: _appointments.length,
      itemBuilder: (_, i) => _apptCard(_appointments[i]),
    );
  }

  Widget _apptCard(AppointmentModel a) {
    final sc = _sc(a.status);
    // الزر دايماً شغّال — لو مفيش ID بيفتح ChatsPage
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── header ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kBlueDark, _kBlue],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              _statusBadge(_sa(a.status), sc),
              const Spacer(),
              const Icon(Icons.person_rounded, color: Colors.white54, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text('د. ${a.doctorName}',
                    style: GoogleFonts.cairo(
                        fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),
          // ── body ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(children: [
              Row(children: [
                Row(children: [
                  const Icon(Icons.calendar_today_rounded, color: _kBlue, size: 14),
                  const SizedBox(width: 4),
                  Text(_fmtDate(a.date),
                      style: GoogleFonts.cairo(
                          fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                ]),
                const SizedBox(width: 14),
                Row(children: [
                  const Icon(Icons.access_time_rounded, color: Colors.grey, size: 14),
                  const SizedBox(width: 4),
                  Text(_fmtTime(a.startTime),
                      style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey.shade600)),
                ]),
                const Spacer(),
                if (a.paymentStatus.isNotEmpty)
                  Text('الدفع: ${_pa(a.paymentStatus)}',
                      style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey.shade400)),
              ]),
              const SizedBox(height: 10),
              // ── زر مراسلة الدكتور — دايماً مفعّل ────────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openChat(
                    context,
                    targetId:       a.doctorId,
                    targetName:     'د. ${a.doctorName}',
                    otherPartyType: 'Doctor',
                    tabIndex:       _tabDoctors,
                    tabController:  _tab,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                  label: Text('مراسلة الدكتور',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kBlue,
                    side: const BorderSide(color: _kBlue),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  ORDERS TAB  (صيدليات)
  // ════════════════════════════════════════════════════════════
  Widget _ordersTab() {
    if (_orders.isEmpty) return _empty('لا توجد طلبات من الصيدليات');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: _orders.length,
      itemBuilder: (_, i) => _orderCard(_orders[i]),
    );
  }

  Widget _orderCard(PharmacyOrderModel o) {
    final sc = _sc(o.status);
    // الزر دايماً شغّال — لو مفيش ID بيفتح ChatsPage
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1B5E20), Color(0xFF43A047)],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              _statusBadge(_sa(o.status), sc),
              const Spacer(),
              const Icon(Icons.local_pharmacy_rounded, color: Colors.white54, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(o.pharmacyName,
                    style: GoogleFonts.cairo(
                        fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(children: [
              Row(children: [
                if (o.paymentStatus != null)
                  Text('الدفع: ${_pa(o.paymentStatus!)}',
                      style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey.shade500)),
                const Spacer(),
                Text('${o.totalAmount.toStringAsFixed(0)} ج.م',
                    style: GoogleFonts.cairo(
                        fontSize: 15, fontWeight: FontWeight.bold,
                        color: const Color(0xFF2E7D32))),
                const SizedBox(width: 4),
                const Icon(Icons.receipt_long_rounded, color: Color(0xFF2E7D32), size: 15),
              ]),
              const SizedBox(height: 10),
              // ── زر مراسلة الصيدلية — دايماً مفعّل ──────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openChat(
                    context,
                    targetId:       o.pharmacyUserId,
                    targetName:     o.pharmacyName,
                    otherPartyType: 'Pharmacy',
                    tabIndex:       _tabPharmacy,
                    tabController:  _tab,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                  label: Text('مراسلة الصيدلية',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2E7D32),
                    side: const BorderSide(color: Color(0xFF2E7D32)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  NURSE TAB  (تمريض)
  // ════════════════════════════════════════════════════════════
  Widget _nurseTab() {
    if (_nurseBooks.isEmpty) return _empty('لا توجد حجوزات تمريض');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: _nurseBooks.length,
      itemBuilder: (_, i) => _nurseCard(_nurseBooks[i]),
    );
  }

  Widget _nurseCard(NurseBookingModel n) {
    final sc = _sc(n.status);

    final hasNurseId = _isValidId(n.nurseId);
    final displayName = (n.nurseName != null && n.nurseName!.isNotEmpty)
        ? n.nurseName!
        : 'الممرض/ة';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF00695C), Color(0xFF00897B)],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              _statusBadge(_sa(n.status), sc),
              const Spacer(),
              const Icon(Icons.medical_information_rounded,
                  color: Colors.white54, size: 16),
              const SizedBox(width: 5),
              // اسم الممرض في الهيدر لو متاح
              Flexible(
                child: Text(
                  hasNurseId ? displayName : 'طلب تمريض',
                  style: GoogleFonts.cairo(
                      fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      '${n.city}${n.governorate.isNotEmpty ? " - ${n.governorate}" : ""}'
                      '${n.addressNote != null && n.addressNote!.isNotEmpty ? "\n${n.addressNote}" : ""}',
                      style: GoogleFonts.cairo(
                          fontSize: 12, color: Colors.grey.shade600, height: 1.5),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.location_on_rounded, color: _kBlue, size: 15),
                ]),
                if (n.bookDetails != null && n.bookDetails!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(n.bookDetails!,
                      style: GoogleFonts.cairo(
                          fontSize: 11, color: Colors.grey.shade400, height: 1.5),
                      textAlign: TextAlign.right,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 4),
                Text(_fmtDT(n.requestDate),
                    style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey.shade400)),
                const SizedBox(height: 10),

                // رسالة إيضاحية + زر معطّل لو مفيش nurseId
                if (!hasNurseId)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.info_outline, size: 13, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text('سيُتاح الشات عند قبول الطلب',
                            style: GoogleFonts.cairo(fontSize: 11, color: Colors.orange)),
                      ],
                    ),
                  ),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    // الممرض: مفعّل بس لو في nurseId — ينتقل لتاب تمريض
                    onPressed: hasNurseId
                        ? () => _openChat(
                              context,
                              targetId:       n.nurseId,
                              targetName:     displayName,
                              otherPartyType: 'Nurse',
                              tabIndex:       _tabNurse,
                              tabController:  _tab,
                            )
                        : null,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                    label: Text(
                      hasNurseId ? 'مراسلة $displayName' : 'لا يوجد ممرض بعد',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: hasNurseId ? const Color(0xFF00695C) : Colors.grey,
                      side: BorderSide(
                          color: hasNurseId ? const Color(0xFF00695C) : Colors.grey.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared Widgets ──────────────────────────────────────────
  Widget _statusBadge(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.22),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.55)),
        ),
        child: Text(label,
            style: GoogleFonts.cairo(
                fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
      );

  Widget _empty(String msg) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_rounded, size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 10),
            Text(msg,
                style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey.shade400),
                textAlign: TextAlign.center),
          ],
        ),
      );

  // ── Format Helpers ──────────────────────────────────────────
  String _fmtDate(String d) {
    try {
      final dt = DateTime.parse(d);
      return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
    } catch (_) { return d; }
  }

  String _fmtTime(String t) {
    if (t.isEmpty) return '';
    final p = t.split(':');
    if (p.length < 2) return t;
    final h = int.tryParse(p[0]) ?? 0;
    final m = p[1].padLeft(2, '0');
    return '${h % 12 == 0 ? 12 : h % 12}:$m ${h >= 12 ? "م" : "ص"}';
  }

  String _fmtDT(String dt) {
    try {
      final d = DateTime.parse(dt);
      return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}'
          '  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) { return dt; }
  }
}