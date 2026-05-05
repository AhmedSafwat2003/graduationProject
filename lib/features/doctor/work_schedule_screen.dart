// lib/features/doctor/work_schedule_screen.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════════
// TIME HELPER — 24h → 12h (ص/م)
// ══════════════════════════════════════════════════════════════════

String _to12h(String t) {
  if (t.isEmpty) return t;
  try {
    final p = t.split(':');
    if (p.length < 2) return t;
    int h = int.parse(p[0]);
    final m = p[1].padLeft(2, '0');
    final suf = h >= 12 ? 'م' : 'ص';
    if (h == 0) h = 12;
    else if (h > 12) h -= 12;
    return '$h:$m $suf';
  } catch (_) { return t; }
}

String _timeRange12h(String from, String to) => '${_to12h(from)} – ${_to12h(to)}';

// ✅ شبكة أوقات جاهزة (from, to كـ HH:mm)
const List<Map<String, String>> _timePresets = [
  {'from': '08:00', 'to': '09:00'},
  {'from': '09:00', 'to': '10:00'},
  {'from': '10:00', 'to': '11:00'},
  {'from': '11:00', 'to': '12:00'},
  {'from': '12:00', 'to': '13:00'},
  {'from': '13:00', 'to': '14:00'},
  {'from': '14:00', 'to': '15:00'},
  {'from': '15:00', 'to': '16:00'},
  {'from': '16:00', 'to': '17:00'},
  {'from': '17:00', 'to': '18:00'},
  {'from': '18:00', 'to': '19:00'},
  {'from': '19:00', 'to': '20:00'},
  {'from': '20:00', 'to': '21:00'},
];

// ══════════════════════════════════════════════════════════════════
// MODEL
// ══════════════════════════════════════════════════════════════════

class AvailableSlot {
  final String id;
  final String day;
  final String from;
  final String to;

  const AvailableSlot({required this.id, required this.day, required this.from, required this.to});

  factory AvailableSlot.fromJson(Map<String, dynamic> j) => AvailableSlot(
        id:   j['id']?.toString()   ?? '',
        day:  j['day']?.toString()  ?? '',
        from: j['from']?.toString() ?? '',
        to:   j['to']?.toString()   ?? '',
      );

  // ✅ timeLabel بيعرض 12h
  String get timeLabel => _timeRange12h(from, to);

  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'from': from, 'to': to};
}

// ══════════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════════

class WorkScheduleScreen extends StatefulWidget {
  const WorkScheduleScreen({Key? key}) : super(key: key);

  @override
  State<WorkScheduleScreen> createState() => _WorkScheduleScreenState();
}

class _WorkScheduleScreenState extends State<WorkScheduleScreen> {
  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);
  static const Color _bg = Color(0xFFF3F4F6);

  List<AvailableSlot> _slots   = [];
  bool                _loading = true;
  bool                _showForm = false;
  String?             _selDay;
  String              _fromTime = '';
  String              _toTime   = '';
  bool                _saving   = false;

  static const _days = ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'];
  static const _dayAr = {
    'Sunday':'الأحد','Monday':'الاثنين','Tuesday':'الثلاثاء',
    'Wednesday':'الأربعاء','Thursday':'الخميس','Friday':'الجمعة','Saturday':'السبت',
  };
  static const _dayColors = [
    Color(0xFF6366F1), Color(0xFF0165FB), Color(0xFF10B981),
    Color(0xFFF59E0B), Color(0xFF8B5CF6), Color(0xFFEF4444), Color(0xFFEC4899),
  ];

  String _arDay(String d) => _dayAr[d] ?? d;
  Color _dayColor(String day) => _dayColors[_days.indexOf(day).clamp(0, _dayColors.length - 1)];

  @override
  void initState() { super.initState(); _loadSlots(); }

  Dio _dio() => Dio(BaseOptions(baseUrl: 'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 15)));

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token') ?? p.getString('access_token') ?? p.getString('doctor_access_token');
  }

  Future<String?> _getDoctorId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('doctor_id');
    if (saved != null && saved.isNotEmpty) return saved;
    final token = await _token();
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final payload = json.decode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map;
        final id = (payload['sub'] ?? payload['nameid'] ??
            payload['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'] ?? payload['id'])?.toString();
        if (id != null && id.isNotEmpty) { await prefs.setString('doctor_id', id); return id; }
      }
    } catch (_) {}
    try {
      final resp = await _dio().get('/api/Doctor/Profile',
          options: Options(headers: {'accept':'text/plain','Authorization':'Bearer $token'}, validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200 && resp.data is Map) {
        final id = resp.data['id']?.toString();
        if (id != null && id.isNotEmpty) { await prefs.setString('doctor_id', id); return id; }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _cacheSlots(List<AvailableSlot> slots) async {
    try {
      final doctorId = await _getDoctorId();
      if (doctorId == null || doctorId.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(slots.map((s) => s.toJson()).toList());
      await prefs.setString('slots_cache_$doctorId', encoded);
      await prefs.setString('slots_cache_last_doctor', encoded);
      await prefs.setString('slots_cache_last_doctor_id', doctorId);
    } catch (_) {}
  }

  Future<void> _loadSlots() async {
    setState(() => _loading = true);
    try {
      final token = await _token();
      if (token == null) return;
      final resp = await _dio().get('/api/Doctor/AvailableSlots',
          options: Options(headers: {'accept':'text/plain','Authorization':'Bearer $token'},
              validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200) {
        final raw = resp.data;
        final list = raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['items'] ?? []) : []) as List;
        final slots = list.whereType<Map<String, dynamic>>().map(AvailableSlot.fromJson).where((s) => s.id.isNotEmpty).toList();
        setState(() => _slots = slots);
        await _cacheSlots(slots);
      }
    } catch (e) { debugPrint('_loadSlots: $e'); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _addSlot() async {
    if (_selDay == null)   { _snack('يرجى اختيار اليوم', err: true); return; }
    if (_fromTime.isEmpty) { _snack('يرجى تحديد وقت البداية', err: true); return; }
    if (_toTime.isEmpty)   { _snack('يرجى تحديد وقت النهاية', err: true); return; }

    setState(() => _saving = true);
    try {
      final token = await _token();
      if (token == null) { _snack('يجب تسجيل الدخول أولاً', err: true); return; }

      final resp = await _dio().post('/api/Doctor/AddAvailability',
          queryParameters: {'Day': _selDay!, 'FromTime': _fromTime.trim(), 'ToTime': _toTime.trim()},
          options: Options(headers: {'accept':'text/plain','Authorization':'Bearer $token'},
              validateStatus: (s) => s != null && s < 600));

      if (!mounted) return;
      if (resp.statusCode == 200 && (resp.data == true || resp.data.toString() == 'true')) {
        _snack('تم إضافة الفترة بنجاح ✅');
        setState(() { _showForm = false; _selDay = null; _fromTime = ''; _toTime = ''; });
        await _loadSlots();
      } else {
        _snack(_errMsg(resp.data, resp.statusCode), err: true);
      }
    } catch (_) { if (mounted) _snack('حدث خطأ في الاتصال', err: true); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  String _errMsg(dynamic d, int? s) {
    if (d is Map) { final m = d['message'] ?? d['title']; if (m != null) return m.toString(); }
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

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bg,
          appBar: _appBar(),
          floatingActionButton: _showForm ? null : FloatingActionButton.extended(
            onPressed: () => setState(() => _showForm = true),
            backgroundColor: _p,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: Text('إضافة فترة', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: _p))
              : RefreshIndicator(color: _p, onRefresh: _loadSlots,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    child: Column(children: [
                      _summaryCard(),
                      const SizedBox(height: 16),
                      if (_showForm) ...[_addForm(), const SizedBox(height: 16)],
                      _slotsList(),
                    ]),
                  )),
        ),
      );

  AppBar _appBar() => AppBar(
        backgroundColor: _p, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('جدول العمل', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          Text('${_slots.length} فترة متاحة', style: GoogleFonts.cairo(fontSize: 11, color: Colors.white.withOpacity(.8))),
        ]),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white), onPressed: _loadSlots)],
      );

  Widget _summaryCard() {
    final Map<String, int> byDay = {};
    for (final s in _slots) byDay[s.day] = (byDay[s.day] ?? 0) + 1;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0047C3), Color(0xFF0165FB), Color(0xFF4D9FFF)],
            begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: _p.withOpacity(.3), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _sumItem('${byDay.length}', 'يوم نشط', Icons.calendar_month_rounded),
          Container(width: 1, height: 50, color: Colors.white.withOpacity(.2)),
          _sumItem('${_slots.length}', 'فترة إجمالاً', Icons.access_time_rounded),
          Container(width: 1, height: 50, color: Colors.white.withOpacity(.2)),
          _sumItem(byDay.isNotEmpty ? _arDay(byDay.keys.first) : '—', 'أقرب يوم', Icons.event_rounded),
        ]),
        if (byDay.isNotEmpty) ...[
          const SizedBox(height: 14),
          Divider(color: Colors.white.withOpacity(.2), thickness: 1),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6,
            children: byDay.entries.map((e) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(20)),
              child: Text('${_arDay(e.key)} (${e.value})', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
            )).toList()),
        ],
      ]),
    );
  }

  Widget _sumItem(String val, String label, IconData icon) => Expanded(
        child: Column(children: [
          Icon(icon, size: 20, color: Colors.white70),
          const SizedBox(height: 4),
          Text(val, style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(label, style: GoogleFonts.cairo(fontSize: 10, color: Colors.white.withOpacity(.8))),
        ]),
      );

  Widget _addForm() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _p.withOpacity(.2), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 14, offset: const Offset(0, 4))]),
        child: Column(children: [
          // Header
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(
              onPressed: () => setState(() { _showForm = false; _selDay = null; }),
              icon: const Icon(Icons.close_rounded, color: Colors.grey), padding: EdgeInsets.zero, constraints: const BoxConstraints(),
            ),
            Row(children: [
              Text('إضافة فترة متاحة', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [_pd, _p]), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.add_rounded, size: 16, color: Colors.white)),
            ]),
          ]),
          Divider(color: Colors.grey.shade100, thickness: 1.2, height: 20),

          // ── اختر اليوم ─────────────────────────────────
          Align(alignment: Alignment.centerRight,
              child: Text('① اختر اليوم', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[700]))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8,
            children: _days.map((d) {
              final sel = _selDay == d; final c = _dayColor(d);
              return GestureDetector(
                onTap: () => setState(() => _selDay = d),
                child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: sel ? c : Colors.white, borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? c : c.withOpacity(.3), width: 1.5),
                      boxShadow: [BoxShadow(color: sel ? c.withOpacity(.3) : Colors.black.withOpacity(.04), blurRadius: sel ? 8 : 2, offset: const Offset(0, 2))]),
                  child: Text(_arDay(d), style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: sel ? Colors.white : c)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // ── شبكة الأوقات الجاهزة ──────────────────────
          Align(alignment: Alignment.centerRight,
              child: Text('② اختر الوقت من الشبكة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[700]))),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.3),
            itemCount: _timePresets.length,
            itemBuilder: (_, i) {
              final p = _timePresets[i];
              final sel = _fromTime == p['from'] && _toTime == p['to'];
              return GestureDetector(
                onTap: () => setState(() { _fromTime = p['from']!; _toTime = p['to']!; }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160), alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? _p : const Color(0xFFF5F8FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? _p : Colors.grey.shade200, width: 1.5),
                    boxShadow: [BoxShadow(color: sel ? _p.withOpacity(.3) : Colors.transparent, blurRadius: 6, offset: const Offset(0, 2))],
                  ),
                  child: Text(
                    // ✅ عرض 12h في الشبكة
                    _timeRange12h(p['from']!, p['to']!),
                    style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w600,
                        color: sel ? Colors.white : Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // ── أو أدخل يدوياً ──────────────────────────────
          Align(alignment: Alignment.centerRight,
              child: Text('أو أدخل وقتاً مخصصاً (HH:mm)', style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[500]))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _timeField(label: 'وقت الانتهاء', hint: '14:00', value: _toTime, onChanged: (v) => setState(() => _toTime = v))),
            const SizedBox(width: 12),
            Expanded(child: _timeField(label: 'وقت البداية', hint: '09:00', value: _fromTime, onChanged: (v) => setState(() => _fromTime = v))),
          ]),

          // ── معاينة الوقت بـ 12h ────────────────────────
          if (_fromTime.isNotEmpty || _toTime.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: _p.withOpacity(.06), borderRadius: BorderRadius.circular(10), border: Border.all(color: _p.withOpacity(.15))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF0165FB)),
                const SizedBox(width: 6),
                Text(
                  _fromTime.isNotEmpty && _toTime.isNotEmpty
                      ? _timeRange12h(_fromTime, _toTime)
                      : _fromTime.isNotEmpty ? _to12h(_fromTime) : _to12h(_toTime),
                  style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: _p),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 18),

          // ── زرار الحفظ ───────────────────────────────────
          SizedBox(
            width: double.infinity, height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_pd, _p, Color(0xFF4D9FFF)]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: _p.withOpacity(.35), blurRadius: 14, offset: const Offset(0, 5))],
              ),
              child: ElevatedButton(
                onPressed: _saving ? null : _addSlot,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: EdgeInsets.zero),
                child: _saving
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 18), const SizedBox(width: 8),
                        Text('حفظ الفترة', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ]),
              ),
            ),
          ),
        ]),
      );

  Widget _timeField({required String label, required String hint, required String value, required void Function(String) onChanged}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700])),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: value, onChanged: onChanged, textAlign: TextAlign.center, keyboardType: TextInputType.datetime,
          style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: _pd),
          decoration: InputDecoration(hintText: hint, hintStyle: GoogleFonts.cairo(color: Colors.grey[300], fontSize: 15),
              filled: true, fillColor: const Color(0xFFF5F8FF), contentPadding: const EdgeInsets.symmetric(vertical: 14),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _p.withOpacity(.2), width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _p, width: 2))),
        ),
      ]);

  Widget _slotsList() {
    if (_slots.isEmpty) return _empty();
    final Map<String, List<AvailableSlot>> grouped = {};
    for (final s in _slots) grouped.putIfAbsent(s.day, () => []).add(s);
    return Column(children: grouped.entries.map((e) => _dayGroup(e.key, e.value)).toList());
  }

  Widget _dayGroup(String day, List<AvailableSlot> slots) {
    final c = _dayColor(day);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 14, offset: const Offset(0, 3))]),
      child: Column(children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: c.withOpacity(.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                border: Border(bottom: BorderSide(color: c.withOpacity(.15)))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
                  child: Text('${slots.length} فترة', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: c))),
              Row(children: [
                Text(_arDay(day), style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold, color: c)),
                const SizedBox(width: 8),
                Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              ]),
            ])),
        ...slots.map((s) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: c.withOpacity(.07), borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.withOpacity(.2), width: 1.5)),
                child: Row(children: [
                  // ✅ timeLabel بيعرض 12h مباشرة
                  Text(s.timeLabel, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: c)),
                  const SizedBox(width: 8),
                  Icon(Icons.access_time_rounded, size: 14, color: c),
                ])),
            Text('#${s.id.length > 6 ? s.id.substring(0, 6) : s.id}',
                style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[400])),
          ]),
        )),
      ]),
    );
  }

  Widget _empty() => Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: _p.withOpacity(.07), shape: BoxShape.circle),
              child: Icon(Icons.calendar_month_rounded, size: 50, color: _p.withOpacity(.4))),
          const SizedBox(height: 18),
          Text('لا توجد فترات متاحة بعد', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[700])),
          const SizedBox(height: 8),
          Text('اضغط على "إضافة فترة" لتحديد أوقات عملك\nوإتاحتها للمرضى للحجز',
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[400], height: 1.6), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton.icon(onPressed: () => setState(() => _showForm = true),
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
              label: Text('إضافة فترة الآن', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: _p, elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12))),
        ]),
      );
}