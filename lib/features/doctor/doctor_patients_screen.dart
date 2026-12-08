// lib/features/doctor/doctor_patients_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/AI%20Part/create_scan_request_sheet.dart';
import 'package:graduation_project/features/doctor/chat/chat_service.dart';
import 'package:graduation_project/features/doctor/chat/doctor_chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════════
// MODEL  —  GET /api/Doctor/MyPatients response
// ══════════════════════════════════════════════════════════════════

class PatientModel {
  final String id;
  final String fullName;
  final String email;
  final String gender;
  final String address;
  final String city;
  final String bloodType;

  const PatientModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.address,
    required this.city,
    required this.bloodType,
  });

  factory PatientModel.fromJson(Map<String, dynamic> j) => PatientModel(
        id:        j['id']?.toString()        ?? '',
        fullName:  j['fullName']?.toString()  ?? '',
        email:     j['email']?.toString()     ?? '',
        gender:    j['gender']?.toString()    ?? '',
        address:   j['address']?.toString()   ?? '',
        city:      j['city']?.toString()      ?? '',
        bloodType: j['bloodType']?.toString() ?? '',
      );

  String get initial =>
      fullName.isNotEmpty ? fullName[0] : '؟';

  Color get avatarColor {
    const colors = [
      Color(0xFF6366F1), Color(0xFFF59E0B), Color(0xFF10B981),
      Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF0165FB),
    ];
    return colors[fullName.hashCode.abs() % colors.length];
  }

  Color get bloodColor {
    switch (bloodType.toUpperCase()) {
      case 'A+': case 'A-':  return const Color(0xFFEF4444);
      case 'B+': case 'B-':  return const Color(0xFFF59E0B);
      case 'O+': case 'O-':  return const Color(0xFF10B981);
      default:               return const Color(0xFF8B5CF6);
    }
  }
}

// ══════════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════════

class DoctorPatientsScreen extends StatefulWidget {
  const DoctorPatientsScreen({Key? key}) : super(key: key);

  @override
  State<DoctorPatientsScreen> createState() => _DoctorPatientsScreenState();
}

class _DoctorPatientsScreenState extends State<DoctorPatientsScreen> {
  static const Color _p = Color(0xFF0165FB);
  static const Color _green = Color(0xFF4CAF82);

  List<PatientModel> _patients  = [];
  bool               _loading   = true;
  String             _search    = '';

  // تتبع أي مريض بيتحمّل المراسلة الخاصة بيه
  final Set<String> _chattingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ════════════════════════════════════════════════════════════
  // API  —  GET /api/Doctor/MyPatients
  // ════════════════════════════════════════════════════════════

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ??
                    prefs.getString('access_token') ??
                    prefs.getString('doctor_access_token') ??
                    prefs.getString('doctor_token');
      if (token == null) { setState(() => _loading = false); return; }

      final dio = Dio(BaseOptions(
        baseUrl:        'https://medix.runasp.net',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ));

      final resp = await dio.get(
        '/api/Doctor/MyPatients',
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (resp.statusCode == 200) {
        final raw  = resp.data;
        final list = raw is List
            ? raw
            : (raw is Map ? (raw['data'] ?? raw['items'] ?? []) : []) as List;
        setState(() {
          _patients = list
              .whereType<Map<String, dynamic>>()
              .map(PatientModel.fromJson)
              .where((p) => p.id.isNotEmpty)
              .toList();
        });
      }
    } catch (_) {}
    finally { if (mounted) setState(() => _loading = false); }
  }

  List<PatientModel> get _filtered {
    final q = _search.toLowerCase();
    if (q.isEmpty) return _patients;
    return _patients.where((p) =>
        p.fullName.toLowerCase().contains(q) ||
        p.city.toLowerCase().contains(q) ||
        p.bloodType.toLowerCase().contains(q)).toList();
  }

  // ════════════════════════════════════════════════════════════
  // CREATE SCAN REQUEST  — يفتح Bottom Sheet
  // ════════════════════════════════════════════════════════════

  Future<void> _openCreateRequest(PatientModel patient) async {
    final created = await CreateScanRequestSheet.show(
      context,
      patientId:   patient.id,
      patientName: patient.fullName,
    );

    if (created && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم إرسال طلب الأشعة لـ ${patient.fullName}',
            style: GoogleFonts.cairo(color: Colors.white),
          ),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  // ════════════════════════════════════════════════════════════
  // OPEN CHAT  — ينشئ/يجيب المحادثة وينقل للشاشة
  // ════════════════════════════════════════════════════════════

  Future<void> _openChat(PatientModel patient) async {
    setState(() => _chattingIds.add(patient.id));
    try {
      final conversationId =
          await ChatService.createOrGetConversation(patient.id);

      if (!mounted) return;

      if (conversationId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذّر فتح المحادثة، حاول مرة أخرى',
              style: GoogleFonts.cairo(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
        return;
      }

      final fakeConversation = ChatConversation(
        conversationId: conversationId,
        otherPartyName: patient.fullName,
        otherPartyImage: null,
        otherPartyType: 'patient',
        lastMessage: null,
        lastMessageTime: null,
        unreadCount: 0,
      );

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ChatMessagesScreen(conversation: fakeConversation),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء فتح المحادثة',
              style: GoogleFonts.cairo(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _chattingIds.remove(patient.id));
    }
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: _appBar(),
          body: Column(children: [
            _searchBar(),
            _statsBar(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _p))
                  : RefreshIndicator(
                      color: _p,
                      onRefresh: _load,
                      child: _filtered.isEmpty
                          ? _empty()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                  14, 12, 14, 40),
                              itemCount: _filtered.length,
                              itemBuilder: (_, i) =>
                                  _patientCard(_filtered[i]),
                            ),
                    ),
            ),
          ]),
        ),
      );

  // ── AppBar ────────────────────────────────────────────────
  AppBar _appBar() => AppBar(
        backgroundColor: _p,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('مرضاي',
              style: GoogleFonts.cairo(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text('${_patients.length} مريض',
              style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: Colors.white.withOpacity(.8))),
        ]),
      );

  // ── Search ────────────────────────────────────────────────
  Widget _searchBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: TextField(
          onChanged: (v) => setState(() => _search = v),
          style: GoogleFonts.cairo(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'ابحث بالاسم أو المدينة أو فصيلة الدم...',
            hintStyle:
                GoogleFonts.cairo(color: Colors.grey[400], fontSize: 13),
            prefixIcon:
                const Icon(Icons.search_rounded, color: _p, size: 20),
            filled: true,
            fillColor: const Color(0xFFF5F8FF),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: _p.withOpacity(.2), width: 1.5)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _p, width: 2)),
          ),
        ),
      );

  // ── Stats bar ─────────────────────────────────────────────
  Widget _statsBar() {
    final genders = <String, int>{};
    for (final p in _patients) {
      genders[p.gender] = (genders[p.gender] ?? 0) + 1;
    }
    final males   = genders['Male']   ?? genders['ذكر']   ?? 0;
    final females = genders['Female'] ?? genders['أنثى']  ?? 0;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Row(children: [
        _miniStat('إجمالي', _patients.length.toString(), _p),
        const SizedBox(width: 10),
        _miniStat('ذكور', males.toString(), const Color(0xFF3B82F6)),
        const SizedBox(width: 10),
        _miniStat('إناث', females.toString(), const Color(0xFFEC4899)),
      ]),
    );
  }

  Widget _miniStat(String label, String val, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(.2), width: 1.5),
          ),
          child: Column(children: [
            Text(val,
                style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 11, color: color.withOpacity(.8))),
          ]),
        ),
      );

  // ── Empty ─────────────────────────────────────────────────
  Widget _empty() => ListView(children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * .5,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: _p.withOpacity(.07), shape: BoxShape.circle),
                child: Icon(Icons.people_outline_rounded,
                    size: 50, color: _p.withOpacity(.4)),
              ),
              const SizedBox(height: 16),
              Text(
                _search.isNotEmpty ? 'لا توجد نتائج' : 'لا يوجد مرضى حتى الآن',
                style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]),
              ),
              const SizedBox(height: 6),
              Text('اسحب للأسفل للتحديث',
                  style: GoogleFonts.cairo(
                      fontSize: 13, color: Colors.grey[400])),
            ],
          ),
        ),
      ]);

  // ════════════════════════════════════════════════════════════
  // PATIENT CARD
  // ════════════════════════════════════════════════════════════

  Widget _patientCard(PatientModel p) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(.04),
                blurRadius: 14,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            // ── Header ───────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Blood type + gender
                Row(children: [
                  if (p.bloodType.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.bloodColor.withOpacity(.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: p.bloodColor.withOpacity(.3),
                            width: 1.5),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(p.bloodType,
                            style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: p.bloodColor)),
                        const SizedBox(width: 4),
                        Icon(Icons.water_drop_rounded,
                            size: 12, color: p.bloodColor),
                      ]),
                    ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p.gender == 'Male' ? '🧔 ذكر' : '👩 أنثى',
                      style: GoogleFonts.cairo(
                          fontSize: 11, color: Colors.grey[600]),
                    ),
                  ),
                ]),

                // Name + avatar
                Row(children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(p.fullName,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1F2937))),
                    if (p.city.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(children: [
                        Text(p.city,
                            style: GoogleFonts.cairo(
                                fontSize: 12, color: Colors.grey[500])),
                        const SizedBox(width: 3),
                        Icon(Icons.location_on_rounded,
                            size: 12, color: Colors.grey[400]),
                      ]),
                    ],
                  ]),
                  const SizedBox(width: 12),
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [p.avatarColor, p.avatarColor.withOpacity(.7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Text(p.initial,
                          style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                  ),
                ]),
              ],
            ),

            // ── Details ──────────────────────────────────
            if (p.email.isNotEmpty || p.address.isNotEmpty) ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey.shade100, thickness: 1),
              const SizedBox(height: 8),
              if (p.email.isNotEmpty)
                _infoRow(Icons.email_outlined, p.email, Colors.grey.shade600),
              if (p.address.isNotEmpty) ...[
                const SizedBox(height: 6),
                _infoRow(Icons.home_outlined, p.address, Colors.grey.shade600),
              ],
            ],

            // ── Actions: مراسلة + طلب أشعة ───────────────
            const SizedBox(height: 14),
            Divider(color: Colors.grey.shade100, thickness: 1),
            const SizedBox(height: 10),
            Row(children: [
              // ── زرار مراسلة ──
              Expanded(
                child: _chattingIds.contains(p.id)
                    ? _loadingBtn(_green)
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _green,
                          side: const BorderSide(color: _green, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 16),
                        label: Text('مراسلة',
                            style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold)),
                        onPressed: () => _openChat(p),
                      ),
              ),
              const SizedBox(width: 10),
              // ── زرار طلب أشعة ──
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _p,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.add_chart_rounded, size: 16),
                  label: Text('طلب أشعة',
                      style: GoogleFonts.cairo(
                          fontSize: 13, fontWeight: FontWeight.bold)),
                  onPressed: () => _openCreateRequest(p),
                ),
              ),
            ]),
          ]),
        ),
      );

  /// زرار loading مؤقت ريثما تتحمّل المحادثة
  Widget _loadingBtn(Color color) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 11),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: null,
        child: SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: color),
        ),
      );

  Widget _infoRow(IconData icon, String text, Color color) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Text(text,
                style: GoogleFonts.cairo(
                    fontSize: 12, color: Colors.grey[600]),
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withOpacity(.08),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 13, color: color),
          ),
        ],
      );
}