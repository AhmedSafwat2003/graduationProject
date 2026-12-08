
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/doctor_review_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

// ══════════════════════════════════════════════════════════════════
// TIME HELPERS — 24h → 12h AM/PM
// ══════════════════════════════════════════════════════════════════

String _to12h(String time24) {
  if (time24.isEmpty) return time24;
  try {
    final parts = time24.split(':');
    if (parts.length < 2) return time24;
    int h = int.parse(parts[0]);
    final m = parts[1].padLeft(2, '0');
    final period = h >= 12 ? 'م' : 'ص';
    if (h == 0) h = 12;
    else if (h > 12) h -= 12;
    return '$h:$m $period';
  } catch (_) { return time24; }
}

String _timeRange12h(String from, String to) => '${_to12h(from)} – ${_to12h(to)}';

// Quick time presets as HH:mm
const List<Map<String, String>> _timePresets = [
  {'from': '08:00', 'to': '09:00', 'label': '8:00 ص – 9:00 ص'},
  {'from': '09:00', 'to': '10:00', 'label': '9:00 ص – 10:00 ص'},
  {'from': '10:00', 'to': '11:00', 'label': '10:00 ص – 11:00 ص'},
  {'from': '11:00', 'to': '12:00', 'label': '11:00 ص – 12:00 م'},
  {'from': '12:00', 'to': '13:00', 'label': '12:00 م – 1:00 م'},
  {'from': '13:00', 'to': '14:00', 'label': '1:00 م – 2:00 م'},
  {'from': '14:00', 'to': '15:00', 'label': '2:00 م – 3:00 م'},
  {'from': '15:00', 'to': '16:00', 'label': '3:00 م – 4:00 م'},
  {'from': '16:00', 'to': '17:00', 'label': '4:00 م – 5:00 م'},
  {'from': '17:00', 'to': '18:00', 'label': '5:00 م – 6:00 م'},
  {'from': '18:00', 'to': '19:00', 'label': '6:00 م – 7:00 م'},
  {'from': '19:00', 'to': '20:00', 'label': '7:00 م – 8:00 م'},
  {'from': '20:00', 'to': '21:00', 'label': '8:00 م – 9:00 م'},
];

// ══════════════════════════════════════════════════════════════════
// SLOT MODEL
// ══════════════════════════════════════════════════════════════════

class SlotModel {
  final String id;
  final String day;
  final String from;
  final String to;
  final bool isBooked;

  SlotModel({required this.id, required this.day, required this.from, required this.to, this.isBooked = false});

  factory SlotModel.fromJson(Map<String, dynamic> j) {
    final id = (j['id'] ?? j['Id'] ?? j['slotId'] ?? '').toString().trim();

    bool isBooked = false;
    final rawBooked = j['isBooked'] ?? j['IsBooked'];
    if (rawBooked is bool)        isBooked = rawBooked;
    else if (rawBooked is int)    isBooked = rawBooked != 0;
    else if (rawBooked is String) isBooked = rawBooked == '1' || rawBooked.toLowerCase() == 'true';

    const intToDay = ['sunday','monday','tuesday','wednesday','thursday','friday','saturday'];
    String day = '';
    final rawDay = j['day'] ?? j['Day'];
    if (rawDay is int) {
      day = rawDay >= 0 && rawDay < 7 ? intToDay[rawDay] : '';
    } else if (rawDay != null) {
      day = rawDay.toString().toLowerCase().trim();
      final asInt = int.tryParse(day);
      if (asInt != null && asInt >= 0 && asInt < 7) day = intToDay[asInt];
    }

    return SlotModel(
      id: id, day: day, isBooked: isBooked,
      from: _extractTime(j['from'] ?? j['From'] ?? j['startTime'] ?? j['StartTime']),
      to:   _extractTime(j['to']   ?? j['To']   ?? j['endTime']   ?? j['EndTime']),
    );
  }

  static String _extractTime(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.contains('T')) {
      final tp = s.split('T').last.split(':');
      if (tp.length >= 2) return '${tp[0]}:${tp[1]}';
    }
    return s;
  }

  String get timeLabel     => _timeRange12h(from, to);
  String get timeLabelRaw  => '$from – $to';
}

// ══════════════════════════════════════════════════════════════════
// DAYS
// ══════════════════════════════════════════════════════════════════

const Map<String, String> _dayArMap = {
  'sunday':'الأحد','monday':'الاثنين','tuesday':'الثلاثاء',
  'wednesday':'الأربعاء','thursday':'الخميس','friday':'الجمعة','saturday':'السبت',
};
const Map<String, int> _dayIndexMap = {
  'sunday':0,'monday':1,'tuesday':2,'wednesday':3,'thursday':4,'friday':5,'saturday':6,
};
String _arDay(String d) => _dayArMap[d.toLowerCase()] ?? d;

// ══════════════════════════════════════════════════════════════════
// BOOKING PAGE
// ══════════════════════════════════════════════════════════════════

class BookingPage extends StatefulWidget {
  final DoctorModel doctor;
  final List<Map<String, dynamic>>? preloadedSlots;
  const BookingPage({super.key, required this.doctor, this.preloadedSlots});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> with TickerProviderStateMixin {
  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);
  static const Color _bg = Color(0xFFF0F4FF);

  late TabController _tabCtrl;
  late AnimationController _entryAnim;
  late Animation<double> _fade;
  late Animation<Offset>  _slide;

  // ── Booking flow ──────────────────────────────────────────────
  int  _step = 0;
  final PageController _pageCtrl = PageController();

  String     _type     = 'clinic';
  SlotModel? _selSlot;
  DateTime?  _selDate;
  String?    _selDayKey;
  final      _notesCtrl = TextEditingController();
  bool       _booking   = false;

  // ── Slots ─────────────────────────────────────────────────────
  List<SlotModel> _slots        = [];
  bool            _slotsLoading = true;

  // ── Patient appointments ──────────────────────────────────────
  List<PatientAppointmentModel> _appts       = [];
  bool                          _apptsLoading = true;
  String?                       _cancellingId;

  // ── Reports ───────────────────────────────────────────────────
  List<PatientReportModel> _reports    = [];
  bool                     _rptLoading = true;

  // ── Grouped slots ─────────────────────────────────────────────
  Map<String, List<SlotModel>> get _slotsByDay {
    final Map<String, List<SlotModel>> g = {};
    for (final s in _slots) {
      g.putIfAbsent(s.day.toLowerCase(), () => []).add(s);
    }
    return Map.fromEntries(g.entries.toList()
      ..sort((a, b) => (_dayIndexMap[a.key] ?? 99).compareTo(_dayIndexMap[b.key] ?? 99)));
  }

  // ── Dates for selected day ─────────────────────────────────────
  List<DateTime> _datesForDay(String dayKey) {
    final dayIdx = _dayIndexMap[dayKey] ?? 0;
    final dtWd = dayIdx == 0 ? DateTime.sunday : dayIdx;
    DateTime cursor = DateTime.now();
    while (cursor.weekday != dtWd) cursor = cursor.add(const Duration(days: 1));
    final dates = <DateTime>[];
    for (int i = 0; i < 4; i++) {
      dates.add(DateTime(cursor.year, cursor.month, cursor.day));
      cursor = cursor.add(const Duration(days: 7));
    }
    return dates;
  }

  // ✅ FIX: _goStep مع debug log
  void _goStep(int s) {
    debugPrint('📍 goStep: $s | selSlot=${_selSlot?.id} | selDay=$_selDayKey | selDate=$_selDate');
    setState(() => _step = s);
    _pageCtrl.animateToPage(s, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
  }

  @override
  void initState() {
    super.initState();
    _tabCtrl   = TabController(length: 3, vsync: this);
    _tabCtrl.addListener(() => setState(() {}));
    _entryAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade  = CurvedAnimation(parent: _entryAnim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, .05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryAnim, curve: Curves.easeOut));
    _entryAnim.forward();
    _loadSlots();
    _loadAppts();
    _loadReports();
  }

  @override
  void dispose() {
    _tabCtrl.dispose(); _pageCtrl.dispose();
    _notesCtrl.dispose(); _entryAnim.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════
  // API
  // ════════════════════════════════════════════════════════════════

  Future<void> _loadSlots() async {
    setState(() {
      _slotsLoading = true;
      _slots = [];
      // ✅ FIX: كلّر الـ selection كلها لما تعمل reload للـ slots
      _selSlot  = null;
      _selDate  = null;
      _selDayKey = null;
    });
    try {
      List<Map<String, dynamic>> rawList = widget.preloadedSlots?.isNotEmpty == true
          ? widget.preloadedSlots!
          : await MedixApiService.getDoctorAvailableSlotsForPatient(doctorId: widget.doctor.id);

      final slots = <SlotModel>[];
      for (final raw in rawList) {
        try {
          final s = SlotModel.fromJson(raw);
          if (s.id.isNotEmpty && s.day.isNotEmpty && !s.isBooked) slots.add(s);
        } catch (_) {}
      }
      setState(() { _slots = slots; _slotsLoading = false; });
      debugPrint('✅ Loaded ${slots.length} slots: ${slots.map((s) => '${s.day}/${s.id.substring(0,8)}').join(', ')}');
    } catch (e) {
      debugPrint('❌ _loadSlots: $e');
      setState(() => _slotsLoading = false);
    }
  }

  Future<void> _loadAppts() async {
    setState(() => _apptsLoading = true);
    final list = await MedixApiService.getPatientAppointments();
    if (mounted) setState(() { _appts = list; _apptsLoading = false; });
  }

  Future<void> _loadReports() async {
    setState(() => _rptLoading = true);
    final list = await MedixApiService.getPatientReports();
    if (mounted) setState(() { _reports = list; _rptLoading = false; });
  }

  // ════════════════════════════════════════════════════════════════
  // ✅ FIXED: _book()
  // - التحقق إن _selSlot فعلاً ينتمي لـ _selDayKey قبل الإرسال
  // - debug log كامل
  // - رسالة واضحة للـ same-day conflict
  // ════════════════════════════════════════════════════════════════
  Future<void> _book() async {
    // ✅ FIX: تأكد إن الـ slot المختار ينتمي لنفس الـ day المختار
    if (_selSlot == null) {
      _snack('يرجى اختيار وقت الموعد أولاً', err: true);
      return;
    }
    if (_selDayKey != null && _selSlot!.day.toLowerCase() != _selDayKey!.toLowerCase()) {
      debugPrint('⚠️ Slot day mismatch! selSlot.day=${_selSlot!.day} != selDayKey=$_selDayKey — clearing slot');
      setState(() { _selSlot = null; });
      _snack('يرجى اختيار وقت الموعد مجدداً', err: true);
      return;
    }

    final slotId = _selSlot!.id;
    if (slotId.isEmpty) {
      _snack('يرجى اختيار وقت الموعد أولاً', err: true);
      return;
    }

    debugPrint('🎯 _book called: slotId=$slotId | slotDay=${_selSlot!.day} | selDayKey=$_selDayKey | selDate=$_selDate | type=$_type');

    setState(() => _booking = true);

    final result = await MedixApiService.bookAppointment(
      doctorId: widget.doctor.id,
      slotId:   slotId,
      type:     _type,
    );

    if (!mounted) return;
    setState(() => _booking = false);

    debugPrint('📋 Book result: $result');

    if (result['success'] == true) {
      _showSuccess();
      _loadAppts();
      _loadSlots();
    } else {
      final msg = result['message']?.toString() ?? 'حدث خطأ';

      // ✅ FIX: تحقق من same-day conflict
      final lowerMsg = msg.toLowerCase();
      final isSameDayConflict = lowerMsg.contains('already have an appointment') ||
          lowerMsg.contains('already have an appointement');

      if (isSameDayConflict) {
        _snack('لديك موعد سابق في نفس هذا اليوم.\nيرجى اختيار يوم آخر.', err: true);
        // ✅ كلّر الاختيار ورجّع للـ step 1
        setState(() {
          _selSlot   = null;
          _selDate   = null;
          _selDayKey = null;
        });
        _goStep(1);
      } else {
        _snack(msg, err: true);

        // ✅ FIX: slotTaken
        if (result['slotTaken'] == true) {
          setState(() { _selSlot = null; _selDate = null; });
          await _loadSlots();
          if (mounted) {
            _goStep(1);
            await Future.delayed(const Duration(milliseconds: 400));
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    title: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.event_busy_rounded, color: Colors.orange.shade600, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Text('الموعد غير متاح', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold)),
                    ]),
                    content: Text(
                      'هذا الموعد تم حجزه للتو من قبل مريض آخر.\nتم تحديث قائمة المواعيد — يرجى اختيار وقت آخر.',
                      style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[700], height: 1.6),
                    ),
                    actions: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0165FB),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('اختر موعداً آخر', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              );
            }
          }
        }
      }
    }
  }

  Future<void> _cancelAppt(String id) async {
    if (id.isEmpty) { _snack('رقم الموعد غير موجود', err: true); return; }
    setState(() => _cancellingId = id);
    final result = await MedixApiService.cancelAppointment(id);
    if (!mounted) return;
    setState(() => _cancellingId = null);
    if (result['success'] == true) {
      _snack('تم إلغاء الموعد بنجاح');
      _loadAppts(); _loadSlots();
    } else {
      _snack(result['message']?.toString() ?? 'حدث خطأ', err: true);
    }
  }

  void _snack(String msg, {bool err = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(err ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(msg, style: GoogleFonts.cairo(color: Colors.white))),
        ]),
        backgroundColor: err ? Colors.red.shade700 : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  void _showSuccess() {
    final dateLabel = _selDate != null
        ? '${_selDate!.day}/${_selDate!.month}/${_selDate!.year}'
        : (_selSlot != null ? _arDay(_selSlot!.day) : '—');
    final timeLabel = _selSlot != null ? '$dateLabel  •  ${_selSlot!.timeLabel}' : '—';

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _SuccessSheet(
        doctorName: widget.doctor.fullName, slotLabel: timeLabel, type: _type,
        onDone: () { Navigator.pop(context); setState(() => _step = 0); _tabCtrl.animateTo(1); },
      ),
    );
  }

  void _confirmCancel(String id, String dateLabel) {
    if (id.isEmpty) { _snack('رقم الموعد غير موجود', err: true); return; }
    showDialog(context: context, builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.cancel_outlined, color: Colors.red.shade600, size: 22)),
          const SizedBox(width: 10),
          Text('إلغاء الموعد', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
        content: Text('هل أنت متأكد من إلغاء موعد $dateLabel؟\nلا يمكن التراجع.',
            style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[700], height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text('تراجع', style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[600]))),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _cancelAppt(id); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text('نعم، إلغاء', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    ));
  }

  // ════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bg,
          body: FadeTransition(opacity: _fade,
            child: SlideTransition(position: _slide,
              child: NestedScrollView(
                headerSliverBuilder: (_, __) => [_appBar()],
                body: TabBarView(controller: _tabCtrl,
                    children: [_bookingTab(), _apptsTab(), _reportsTab()]),
              ),
            ),
          ),
        ),
      );

  SliverAppBar _appBar() => SliverAppBar(
        expandedHeight: 210, pinned: true,
        backgroundColor: _pd, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () {
            if (_tabCtrl.index == 0 && _step > 0) _goStep(_step - 1);
            else Navigator.pop(context);
          },
        ),
        title: AnimatedSwitcher(duration: const Duration(milliseconds: 250),
          child: Text(
            _tabCtrl.index == 0
                ? ['نوع الزيارة','اختر الموعد','ملاحظاتك','تأكيد الحجز'][_step.clamp(0,3)]
                : _tabCtrl.index == 1 ? 'مواعيدي' : 'تقاريري',
            key: ValueKey('${_tabCtrl.index}_$_step'),
            style: GoogleFonts.cairo(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.15), borderRadius: BorderRadius.circular(14)),
            child: TabBar(controller: _tabCtrl,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              labelColor: _p, unselectedLabelColor: Colors.white.withOpacity(.85),
              labelStyle: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
              unselectedLabelStyle: GoogleFonts.cairo(fontSize: 13),
              tabs: const [Tab(text: 'حجز موعد'), Tab(text: 'مواعيدي'), Tab(text: 'تقاريري')],
            ),
          ),
        ),
        flexibleSpace: FlexibleSpaceBar(background: _hero()),
      );

  Widget _hero() => Stack(fit: StackFit.expand, children: [
        Container(decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF002FA7), Color(0xFF0165FB), Color(0xFF4D9FFF)]))),
        Positioned(top: -50, right: -50, child: Container(width: 200, height: 200,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.05)))),
        Positioned(top: 72, left: 20, right: 20, child: _DoctorHeroCard(doctor: widget.doctor)),
      ]);

  // ════════════════════════════════════════════════════════════════
  // TAB 0 — BOOKING
  // ════════════════════════════════════════════════════════════════

  Widget _bookingTab() => Column(children: [
        _StepIndicator(currentStep: _step, totalSteps: 4),
        Expanded(child: PageView(controller: _pageCtrl, physics: const NeverScrollableScrollPhysics(),
            children: [_step0(), _step1(), _step2(), _step3()])),
      ]);

  Widget _step0() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
        child: Column(children: [
          _SectionHeader(title: 'كيف تريد الكشف؟', subtitle: 'اختر نوع زيارتك للدكتور'),
          const SizedBox(height: 20),
          Row(children: [
            _VisitTypeCard(label: 'كشف في العيادة', sub: 'حضور شخصي', icon: Icons.local_hospital_rounded,
                value: 'clinic', selected: _type == 'clinic', color: Colors.teal,
                onTap: () => setState(() => _type = 'clinic')),
            const SizedBox(width: 14),
           
          ]),
          const SizedBox(height: 32),
          _NextBtn(label: 'التالي — اختر الموعد', onTap: () => _goStep(1)),
        ]),
      );

  Widget _step1() {
    final sbd = _slotsByDay;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton.icon(
            onPressed: _slotsLoading ? null : _loadSlots,
            icon: _slotsLoading
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _p))
                : const Icon(Icons.refresh_rounded, size: 16, color: _p),
            label: Text('تحديث', style: GoogleFonts.cairo(fontSize: 12, color: _p)),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
          ),
          _SectionHeader(title: 'اختر الموعد', subtitle: 'المواعيد المتاحة مع الدكتور'),
        ]),
        const SizedBox(height: 16),

        if (_slotsLoading) ...[
          const SizedBox(height: 60),
          const Center(child: CircularProgressIndicator(color: _p)),
          const SizedBox(height: 12),
          Center(child: Text('جاري جلب المواعيد...', style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey))),
        ] else if (sbd.isEmpty) ...[
          _EmptySlots(onRefresh: _loadSlots),
        ] else ...[

          // ══ 1) اختر اليوم ══
          Align(alignment: Alignment.centerRight,
              child: Text('① اختر اليوم', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8,
            children: sbd.entries.map((e) {
              final sel = _selDayKey == e.key;
              const dayColors = {
                'sunday': Color(0xFF6366F1), 'monday': Color(0xFF0165FB),
                'tuesday': Color(0xFF10B981), 'wednesday': Color(0xFFF59E0B),
                'thursday': Color(0xFF8B5CF6), 'friday': Color(0xFFEF4444), 'saturday': Color(0xFFEC4899),
              };
              final c = dayColors[e.key] ?? _p;
              return GestureDetector(
                onTap: () {
                  debugPrint('🗓 Day selected: ${e.key} | clearing slot & date');
                  setState(() {
                    // ✅ FIX: كلّر الـ slot والـ date لما تغير اليوم
                    _selDayKey = e.key;
                    _selDate   = null;
                    _selSlot   = null;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? c : Colors.white, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sel ? c : c.withOpacity(.3), width: 1.5),
                    boxShadow: [BoxShadow(color: sel ? c.withOpacity(.3) : Colors.black.withOpacity(.04), blurRadius: sel ? 10 : 4, offset: const Offset(0, 2))],
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_arDay(e.key), style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                    const SizedBox(height: 3),
                    Text('${e.value.length} وقت', style: GoogleFonts.cairo(fontSize: 10, color: sel ? Colors.white.withOpacity(.8) : Colors.grey[500])),
                  ]),
                ),
              );
            }).toList(),
          ),

          // ══ 2) اختر التاريخ ══
          if (_selDayKey != null) ...[
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _p.withOpacity(.08), borderRadius: BorderRadius.circular(20)),
                  child: Text('4 تواريخ قادمة', style: GoogleFonts.cairo(fontSize: 11, color: _p))),
              Text('② اختر التاريخ', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
            ]),
            const SizedBox(height: 10),
            _DatePicker(
              dates: _datesForDay(_selDayKey!),
              selected: _selDate,
              onSelected: (d) {
                debugPrint('📅 Date selected: $d | clearing slot');
                setState(() {
                  // ✅ FIX: كلّر الـ slot لما تغير التاريخ
                  _selDate = d;
                  _selSlot = null;
                });
              },
            ),
          ],

          // ══ 3) اختر الوقت ══
          if (_selDayKey != null && _selDate != null) ...[
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.green.withOpacity(.08), borderRadius: BorderRadius.circular(20)),
                  child: Text('${sbd[_selDayKey]?.length ?? 0} وقت متاح', style: GoogleFonts.cairo(fontSize: 11, color: Colors.green.shade700))),
              Text('③ اختر الوقت', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
            ]),
            const SizedBox(height: 12),
            _SlotGrid(
              // ✅ FIX: بس بنعرض الـ slots اللي بتاعة الـ day المختار
              slots: sbd[_selDayKey] ?? [],
              selected: _selSlot,
              onSelect: (s) {
                debugPrint('⏰ Slot selected: id=${s.id} day=${s.day} | dayKey=$_selDayKey');
                // ✅ FIX: تأكد إن الـ slot بتاع نفس الـ day قبل ما تحدده
                if (s.day.toLowerCase() == (_selDayKey ?? '').toLowerCase()) {
                  setState(() => _selSlot = s);
                } else {
                  debugPrint('⚠️ Slot day mismatch prevented: slot.day=${s.day} != dayKey=$_selDayKey');
                }
              },
            ),
          ],

          // ══ ملخص الاختيار ══
          if (_selSlot != null && _selDate != null) ...[
            const SizedBox(height: 18),
            _SelectionSummary(slot: _selSlot!, date: _selDate!),
            const SizedBox(height: 20),
            _NextBtn(label: 'التالي — ملاحظاتك', onTap: () => _goStep(2)),
          ] else ...[
            const SizedBox(height: 20),
            AnimatedOpacity(
              opacity: _selDayKey != null && _selDate != null ? 1 : 0.4,
              duration: const Duration(milliseconds: 200),
              child: _NextBtn(
                label: 'التالي — ملاحظاتك',
                onTap: () {
                  if (_selSlot == null) { _snack('يرجى اختيار وقت الموعد', err: true); return; }
                  _goStep(2);
                },
              ),
            ),
          ],
        ],
      ]),
    );
  }

  Widget _step2() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
        child: Column(children: [
          _SectionHeader(title: 'هل لديك ملاحظات؟', subtitle: 'أخبر الدكتور عن أعراضك (اختياري)'),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 16, offset: const Offset(0, 4))]),
            child: TextField(controller: _notesCtrl, maxLines: 6, textAlign: TextAlign.right,
              style: GoogleFonts.cairo(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'مثال: أشعر بألم في الصدر منذ أسبوعين...',
                hintStyle: GoogleFonts.cairo(color: Colors.grey[400], fontSize: 13),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.all(18),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _NextBtn(label: 'التالي — راجع الحجز', onTap: () => _goStep(3)),
          const SizedBox(height: 10),
          TextButton(onPressed: () { _notesCtrl.clear(); _goStep(3); },
              child: Text('تخطي — بدون ملاحظات', style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[500]))),
        ]),
      );

  Widget _step3() {
    final dateLabel = _selDate != null
        ? '${_selDate!.day}/${_selDate!.month}/${_selDate!.year}'
        : (_selSlot != null ? _arDay(_selSlot!.day) : '—');
    final timeLabel = _selSlot != null ? '$dateLabel  •  ${_selSlot!.timeLabel}' : '—';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
      child: Column(children: [
        _SectionHeader(title: 'راجع حجزك', subtitle: 'تأكد من التفاصيل قبل الإرسال'),
        const SizedBox(height: 20),
        _DoctorConfirmCard(doctor: widget.doctor),
        const SizedBox(height: 14),
        // ✅ FIX: عرض debug info للـ slot المختار في confirmation
        if (_selSlot != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('يوم ${_arDay(_selSlot!.day)} — ${_selSlot!.timeLabel}',
                  style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500])),
              const SizedBox(width: 4),
              Icon(Icons.info_outline_rounded, size: 12, color: Colors.grey[400]),
            ]),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 16, offset: const Offset(0, 4))]),
          child: Column(children: [
            _ConfirmRow(icon: Icons.calendar_today_rounded, label: 'الموعد', value: timeLabel, color: _p),
            Divider(color: Colors.grey.shade100, height: 1),
           
            if (_notesCtrl.text.trim().isNotEmpty) ...[
              Divider(color: Colors.grey.shade100, height: 1),
              _ConfirmRow(icon: Icons.notes_rounded, label: 'ملاحظات', value: _notesCtrl.text.trim(), color: Colors.orange.shade600),
            ],
          ]),
        ),
        const SizedBox(height: 28),
        _ConfirmBookingBtn(loading: _booking, onTap: _book),
        const SizedBox(height: 12),
        TextButton.icon(onPressed: () => _goStep(1),
            icon: const Icon(Icons.edit_calendar_outlined, size: 16),
            label: Text('تعديل الموعد', style: GoogleFonts.cairo(fontSize: 14)),
            style: TextButton.styleFrom(foregroundColor: Colors.grey[600])),
      ]),
    );
  }

// ════════════════════════════════════════════════════════════════
  // TAB 1 — APPOINTMENTS
  // ════════════════════════════════════════════════════════════════

  Widget _apptsTab() {
    if (_apptsLoading) return const Center(child: CircularProgressIndicator(color: _p));
    if (_appts.isEmpty) return _emptyState(Icons.calendar_today_outlined, 'لا توجد مواعيد', 'احجز موعدك الأول من تبويب "حجز موعد"');
    
    return RefreshIndicator(
      color: _p, 
      onRefresh: _loadAppts,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        itemCount: _appts.length,
        itemBuilder: (context, i) {
          final a = _appts[i];
          
          // تأمين التحقق من حالة الموعد لمنع الـ Null Pointer Error
          final statusString = (a.status ?? '').toString().toLowerCase();
          final isCompleted = statusString == 'completed' || 
                              statusString == 'مكتمل' || 
                              statusString == 'success';

          return Container(
  margin: const EdgeInsets.only(bottom: 14),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 14, offset: const Offset(0, 3))],
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // الكارت الأصلي — بس بدون margin وبدون boxShadow
      _PatientApptCard(
        appt: a,
        cancelling: _cancellingId == a.id,
        onCancel: () => _confirmCancel(a.id, a.date),
      ),

      if (isCompleted)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade100),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    final bool? refreshed = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DoctorReviewPage(
                          doctorId: widget.doctor.id,
                          doctorName: widget.doctor.fullName,
                        ),
                      ),
                    );
                    if (refreshed == true) _loadAppts();
                  },
                  icon: const Icon(Icons.rate_review_rounded, size: 16, color: Colors.white),
                  label: Text(
                    'تقييم الطبيب وترك تعليق',
                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    elevation: 0,
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'كشف مكتمل',
                      style: GoogleFonts.cairo(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ],
  ),
);
        },
      ),
    );
  }
  // ════════════════════════════════════════════════════════════════
  // TAB 2 — REPORTS
  // ════════════════════════════════════════════════════════════════

  Widget _reportsTab() {
    if (_rptLoading) return const Center(child: CircularProgressIndicator(color: _p));
    if (_reports.isEmpty) return _emptyState(Icons.description_outlined, 'لا توجد تقارير', 'ستظهر هنا تقاريرك الطبية');
    return RefreshIndicator(color: _p, onRefresh: _loadReports,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          itemCount: _reports.length,
          itemBuilder: (_, i) => _ReportCard(report: _reports[i]),
        ));
  }

  Widget _emptyState(IconData icon, String title, String sub) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: _p.withOpacity(.07), shape: BoxShape.circle),
              child: Icon(icon, size: 52, color: _p.withOpacity(.45))),
          const SizedBox(height: 18),
          Text(title, style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.grey[700])),
          const SizedBox(height: 6),
          Text(sub, style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[400]), textAlign: TextAlign.center),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// DATE PICKER — أفقي
// ══════════════════════════════════════════════════════════════════

class _DatePicker extends StatelessWidget {
  final List<DateTime> dates;
  final DateTime?      selected;
  final void Function(DateTime) onSelected;

  const _DatePicker({required this.dates, required this.selected, required this.onSelected});

  static const Color _p = Color(0xFF0165FB);
  static const _months = ['','يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
  static const _wdays  = ['','الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت','الأحد'];

  bool _isSame(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, reverse: true,
          itemCount: dates.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final d = dates[i];
            final sel = selected != null && _isSame(d, selected!);
            return GestureDetector(
              onTap: () => onSelected(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180), width: 80,
                decoration: BoxDecoration(
                  color: sel ? _p : Colors.white, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: sel ? _p : Colors.grey.shade200, width: 1.5),
                  boxShadow: [BoxShadow(color: sel ? _p.withOpacity(.3) : Colors.black.withOpacity(.04), blurRadius: sel ? 10 : 4, offset: const Offset(0,2))],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_wdays[d.weekday], style: GoogleFonts.cairo(fontSize: 10, color: sel ? Colors.white.withOpacity(.8) : Colors.grey[500])),
                  const SizedBox(height: 2),
                  Text('${d.day}', style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                  Text(_months[d.month], style: GoogleFonts.cairo(fontSize: 10, color: sel ? Colors.white.withOpacity(.8) : Colors.grey[500])),
                ]),
              ),
            );
          },
        ),
      );
}

// ══════════════════════════════════════════════════════════════════
// SLOT GRID — 12h
// ══════════════════════════════════════════════════════════════════

class _SlotGrid extends StatelessWidget {
  final List<SlotModel> slots;
  final SlotModel?      selected;
  final void Function(SlotModel) onSelect;
  const _SlotGrid({required this.slots, required this.selected, required this.onSelect});

  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3);

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.4),
        itemCount: slots.length,
        itemBuilder: (_, i) {
          final s = slots[i]; final sel = selected?.id == s.id;
          return GestureDetector(
            onTap: () => onSelect(s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180), alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                gradient: sel ? const LinearGradient(colors: [_pd, _p], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                color: sel ? null : Colors.white, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: sel ? Colors.transparent : _p.withOpacity(.2), width: 1.5),
                boxShadow: [BoxShadow(color: sel ? _p.withOpacity(.35) : Colors.black.withOpacity(.04), blurRadius: sel ? 10 : 4, offset: const Offset(0, 2))],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.access_time_rounded, size: 14, color: sel ? Colors.white.withOpacity(.8) : Colors.grey[400]),
                const SizedBox(width: 6),
                Flexible(child: Text(
                  '${_to12h(s.from)} – ${_to12h(s.to)}',
                  style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold,
                      color: sel ? Colors.white : Colors.black87),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                )),
              ]),
            ),
          );
        },
      );
}

// ══════════════════════════════════════════════════════════════════
// SELECTION SUMMARY
// ══════════════════════════════════════════════════════════════════

class _SelectionSummary extends StatelessWidget {
  final SlotModel slot; final DateTime date;
  const _SelectionSummary({required this.slot, required this.date});
  static const Color _p = Color(0xFF0165FB);
  static const _months = ['','يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [_p.withOpacity(.08), Colors.blue.shade50], begin: Alignment.topRight, end: Alignment.bottomLeft),
          borderRadius: BorderRadius.circular(14), border: Border.all(color: _p.withOpacity(.2)),
        ),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${_arDay(slot.day)}  ${date.day} ${_months[date.month]} ${date.year}',
                style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: _p)),
            const SizedBox(height: 4),
            Text('⏰ ${_to12h(slot.from)} – ${_to12h(slot.to)}',
                style: GoogleFonts.cairo(fontSize: 13, color: Colors.black87)),
          ])),
          const SizedBox(width: 12),
          Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _p, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 18)),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// PATIENT APPOINTMENT CARD — 12h
// ══════════════════════════════════════════════════════════════════

class _PatientApptCard extends StatelessWidget {
  final PatientAppointmentModel appt;
  final bool cancelling;
  final VoidCallback onCancel;
  const _PatientApptCard({required this.appt, required this.cancelling, required this.onCancel});

  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3);

  String _statusLabel(String s) => switch (s.toLowerCase()) {
    'confirmed' => 'مؤكد', 'cancelled' => 'ملغي', 'completed' => 'مكتمل', _ => 'قيد الانتظار',
  };
  Color _statusColor(String s) => switch (s.toLowerCase()) {
    'confirmed' => Colors.green.shade600, 'cancelled' => Colors.red.shade600,
    'completed' => Colors.teal.shade600, _ => Colors.orange.shade700,
  };
  Color _statusBg(String s) => switch (s.toLowerCase()) {
    'confirmed' => const Color(0xFFD1FAE5), 'cancelled' => const Color(0xFFFEE2E2),
    'completed' => const Color(0xFFCCFBF1), _ => const Color(0xFFFEF3C7),
  };

  String _mapTime12h(Map<String, dynamic> t) {
    final h = (t['hour'] ?? t['Hour'] ?? 0) as int;
    final m = (t['minute'] ?? t['Minute'] ?? 0) as int;
    final hh = h.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return _to12h('$hh:$mm');
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
          ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _statusBg(appt.status), borderRadius: BorderRadius.circular(20)),
                  child: Text(_statusLabel(appt.status), style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: _statusColor(appt.status)))),
              const Spacer(),
              if (appt.type.isNotEmpty)
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: (appt.type == 'online' ? Colors.purple : Colors.teal).withOpacity(.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(appt.type == 'online' ? 'أونلاين' : 'عيادة',
                        style: GoogleFonts.cairo(fontSize: 10, color: appt.type == 'online' ? Colors.purple : Colors.teal.shade700, fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 12),
            _Row(icon: Icons.person_rounded, label: 'الطبيب', value: 'د. ${appt.doctorName}', color: _pd),
            const SizedBox(height: 6),
            _Row(icon: Icons.calendar_today_rounded, label: 'التاريخ', value: appt.date.isNotEmpty ? appt.date : '—', color: _p),
            const SizedBox(height: 6),
            _Row(icon: Icons.access_time_rounded, label: 'الوقت',
                value: '${_mapTime12h(appt.startTime)} – ${_mapTime12h(appt.endTime)}',
                color: _pd),
            if (appt.id.isNotEmpty &&
                appt.status.toLowerCase() != 'cancelled' &&
                appt.status.toLowerCase() != 'completed') ...[
              const SizedBox(height: 12),
              Divider(color: Colors.grey.shade100, thickness: 1),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, height: 40,
                child: cancelling
                    ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: _p, strokeWidth: 2.5)))
                    : OutlinedButton.icon(
                        onPressed: onCancel,
                        icon: Icon(Icons.cancel_outlined, size: 16, color: Colors.red.shade600),
                        label: Text('إلغاء الموعد', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.red.shade600)),
                        style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.red.shade200, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      ),
              ),
            ],
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  final IconData icon; final String label, value; final Color color;
  const _Row({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Expanded(child: Text(value, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87), textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 6),
        Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, size: 13, color: color)),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500])),
      ]);
}

// ══════════════════════════════════════════════════════════════════
// SMALL WIDGETS
// ══════════════════════════════════════════════════════════════════

class _StepIndicator extends StatelessWidget {
  final int currentStep, totalSteps;
  const _StepIndicator({required this.currentStep, required this.totalSteps});
  static const Color _p = Color(0xFF0165FB);

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white, padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(children: List.generate(totalSteps * 2 - 1, (i) {
          if (i.isOdd) {
            final done = i ~/ 2 < currentStep;
            return Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 300), height: 3,
                decoration: BoxDecoration(color: done ? _p : Colors.grey.shade200, borderRadius: BorderRadius.circular(4))));
          }
          final s = i ~/ 2; final done = s < currentStep; final cur = s == currentStep;
          return AnimatedContainer(duration: const Duration(milliseconds: 300), width: cur ? 34 : 28, height: cur ? 34 : 28,
              decoration: BoxDecoration(shape: BoxShape.circle, color: (done || cur) ? _p : Colors.grey.shade200,
                  boxShadow: cur ? [BoxShadow(color: _p.withOpacity(.35), blurRadius: 8, offset: const Offset(0,2))] : null),
              child: Center(child: done
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                  : Text('${s+1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cur ? Colors.white : Colors.grey.shade400))));
        })),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title, subtitle;
  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 4),
        Text(subtitle, style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[500])),
      ]);
}

class _DoctorHeroCard extends StatelessWidget {
  final DoctorModel doctor;
  const _DoctorHeroCard({required this.doctor});

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 52, height: 52,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(.6), width: 2),
                image: doctor.img?.isNotEmpty == true ? DecorationImage(image: NetworkImage(doctor.img!), fit: BoxFit.cover) : null,
                color: Colors.white.withOpacity(.2)),
            child: doctor.img?.isNotEmpty != true ? const Icon(Icons.person_rounded, size: 28, color: Colors.white70) : null),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('د. ${doctor.fullName}', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
          if (doctor.degree?.isNotEmpty == true) Text(doctor.degree!, style: GoogleFonts.cairo(fontSize: 11, color: Colors.white.withOpacity(.8))),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.star_rounded, size: 13, color: Colors.amber), const SizedBox(width: 3),
            Text(doctor.rattingAverage.toStringAsFixed(1), style: GoogleFonts.cairo(fontSize: 12, color: Colors.white.withOpacity(.9))),
            if (doctor.city.isNotEmpty) ...[const SizedBox(width: 10), const Icon(Icons.location_on_rounded, size: 12, color: Colors.white70), const SizedBox(width: 2),
              Text(doctor.city, style: GoogleFonts.cairo(fontSize: 11, color: Colors.white.withOpacity(.8)))],
          ]),
        ]),
      ]);
}

class _VisitTypeCard extends StatelessWidget {
  final String label, sub, value; final bool selected;
  final IconData icon; final Color color; final VoidCallback onTap;
  const _VisitTypeCard({required this.label, required this.sub, required this.icon, required this.value, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(onTap: onTap,
          child: AnimatedContainer(duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            decoration: BoxDecoration(color: selected ? color : Colors.white, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: selected ? color : Colors.grey.shade200, width: 1.8),
                boxShadow: [BoxShadow(color: selected ? color.withOpacity(.3) : Colors.black.withOpacity(.04), blurRadius: selected ? 14 : 6, offset: const Offset(0, 3))]),
            child: Column(children: [
              Container(padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? Colors.white.withOpacity(.2) : color.withOpacity(.1)),
                  child: Icon(icon, size: 30, color: selected ? Colors.white : color)),
              const SizedBox(height: 10),
              Text(label, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: selected ? Colors.white : Colors.black87), textAlign: TextAlign.center),
              const SizedBox(height: 3),
              Text(sub, style: GoogleFonts.cairo(fontSize: 11, color: selected ? Colors.white.withOpacity(.8) : Colors.grey[500])),
              if (selected) ...[const SizedBox(height: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.25), borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_rounded, size: 12, color: Colors.white), const SizedBox(width: 4),
                      Text('محدد', style: GoogleFonts.cairo(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                    ]))],
            ]),
          ),
        ),
      );
}

class _EmptySlots extends StatelessWidget {
  final VoidCallback onRefresh;
  const _EmptySlots({required this.onRefresh});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.orange.withOpacity(.08), shape: BoxShape.circle),
              child: Icon(Icons.event_busy_rounded, size: 52, color: Colors.orange.shade400)),
          const SizedBox(height: 16),
          Text('لا توجد مواعيد متاحة', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[700])),
          const SizedBox(height: 8),
          Text('الدكتور لم يضف مواعيده بعد\nأو كل المواعيد محجوزة.',
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[500], height: 1.6), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text('إعادة المحاولة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF0165FB),
                  side: const BorderSide(color: Color(0xFF0165FB), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10))),
        ]),
      );
}

class _DoctorConfirmCard extends StatelessWidget {
  final DoctorModel doctor;
  const _DoctorConfirmCard({required this.doctor});
  static const Color _p = Color(0xFF0165FB);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: LinearGradient(colors: [_p.withOpacity(.06), Colors.blue.shade50], begin: Alignment.topRight, end: Alignment.bottomLeft),
            borderRadius: BorderRadius.circular(18), border: Border.all(color: _p.withOpacity(.12))),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('د. ${doctor.fullName}', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
            if (doctor.degree?.isNotEmpty == true) ...[const SizedBox(height: 3), Text(doctor.degree!, style: GoogleFonts.cairo(fontSize: 12, color: _p, fontWeight: FontWeight.w600))],
            if (doctor.city.isNotEmpty) ...[const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(doctor.city, style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600])),
                const SizedBox(width: 4), Icon(Icons.location_on_rounded, size: 13, color: Colors.grey[500]),
              ])],
          ])),
          const SizedBox(width: 14),
          Container(width: 62, height: 62,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: _p.withOpacity(.2), width: 1.8),
                  image: doctor.img?.isNotEmpty == true ? DecorationImage(image: NetworkImage(doctor.img!), fit: BoxFit.cover) : null,
                  color: Colors.grey.shade100),
              child: doctor.img?.isNotEmpty != true ? Icon(Icons.person_rounded, size: 34, color: Colors.grey[400]) : null),
        ]),
      );
}

class _ConfirmRow extends StatelessWidget {
  final IconData icon; final String label, value; final Color color;
  const _ConfirmRow({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(value, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87), textAlign: TextAlign.right)),
          const SizedBox(width: 12),
          Column(children: [
            Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(9)),
                child: Icon(icon, size: 15, color: color)),
            const SizedBox(height: 3),
            Text(label, style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500])),
          ]),
        ]),
      );
}

class _NextBtn extends StatelessWidget {
  final String label; final VoidCallback onTap;
  const _NextBtn({required this.label, required this.onTap});
  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3), _ac = Color(0xFF4D9FFF);

  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity, height: 56,
        child: DecoratedBox(decoration: BoxDecoration(gradient: const LinearGradient(colors: [_pd, _p, _ac]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _p.withOpacity(.38), blurRadius: 18, offset: const Offset(0, 7))]),
          child: ElevatedButton(onPressed: onTap,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(width: 8), const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
            ]),
          ),
        ));
}

class _ConfirmBookingBtn extends StatelessWidget {
  final bool loading; final VoidCallback onTap;
  const _ConfirmBookingBtn({required this.loading, required this.onTap});
  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3), _ac = Color(0xFF4D9FFF);

  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity, height: 58,
        child: DecoratedBox(decoration: BoxDecoration(gradient: const LinearGradient(colors: [_pd, _p, _ac]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _p.withOpacity(.4), blurRadius: 18, offset: const Offset(0, 7))]),
          child: ElevatedButton(onPressed: loading ? null : onTap,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: loading
                ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 22), const SizedBox(width: 10),
                    Text('تأكيد الحجز', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
                  ]),
          ),
        ));
}

class _SuccessSheet extends StatelessWidget {
  final String doctorName, slotLabel, type; final VoidCallback onDone;
  const _SuccessSheet({required this.doctorName, required this.slotLabel, required this.type, required this.onDone});
  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3), _ac = Color(0xFF4D9FFF);

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 28),
            Container(width: 86, height: 86,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: [BoxShadow(color: Colors.green.withOpacity(.35), blurRadius: 20, offset: const Offset(0, 8))]),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 46)),
            const SizedBox(height: 18),
            Text('تم الحجز بنجاح! 🎉', style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('د. $doctorName', style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[600])),
            const SizedBox(height: 8),
            Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.shade200)),
                child: Row(children: [
                  Expanded(child: Text('موعدك الآن قيد الانتظار — سيتم التأكيد من الدكتور',
                      style: GoogleFonts.cairo(fontSize: 12, color: Colors.orange.shade800), textAlign: TextAlign.right)),
                  const SizedBox(width: 6), Icon(Icons.hourglass_top_rounded, size: 16, color: Colors.orange.shade700),
                ])),
            const SizedBox(height: 14),
            Container(width: double.infinity, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  _SR(icon: Icons.access_time_rounded, label: 'الموعد', value: slotLabel, color: _p),
                  const SizedBox(height: 10),
                
                ])),
            const SizedBox(height: 22),
            SizedBox(width: double.infinity, height: 54,
                child: DecoratedBox(decoration: BoxDecoration(gradient: const LinearGradient(colors: [_pd, _p, _ac]),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: _p.withOpacity(.4), blurRadius: 14, offset: const Offset(0, 5))]),
                    child: ElevatedButton(onPressed: onDone,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: Text('رائع! — عرض مواعيدي', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white))))),
          ]),
        ),
      );
}

class _SR extends StatelessWidget {
  final IconData icon; final String label, value; final Color color;
  const _SR({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Expanded(child: Text(value, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600), textAlign: TextAlign.right)),
        const SizedBox(width: 10),
        Text(label, style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[600])),
        const SizedBox(width: 8),
        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: color)),
      ]);
}

// ══════════════════════════════════════════════════════════════════
// REPORT CARD
// ══════════════════════════════════════════════════════════════════

class _ReportCard extends StatelessWidget {
  final PatientReportModel report;
  const _ReportCard({required this.report});
  static const Color _p = Color(0xFF0165FB), _pd = Color(0xFF0047C3);

  String _fmt(String raw) {
    if (raw.isEmpty) return '';
    try { final d = DateTime.parse(raw); return '${d.year}/${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}'; }
    catch (_) { return raw.split('T').first; }
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 14, offset: const Offset(0,3))]),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _p.withOpacity(.08), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.description_rounded, color: Color(0xFF0165FB), size: 20)),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('د. ${report.doctorName}', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
                if (report.doctorSpecialization.isNotEmpty)
                  Text(report.doctorSpecialization, style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600])),
              ]),
            ]),
            const SizedBox(height: 12),
            Divider(color: Colors.grey.shade100, thickness: 1),
            const SizedBox(height: 10),
            if (report.aiReportOutput?.isNotEmpty == true) ...[
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('تقرير الذكاء الاصطناعي', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: _pd)),
                const SizedBox(width: 6),
                Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: _p.withOpacity(.1), borderRadius: BorderRadius.circular(7)),
                    child: const Icon(Icons.smart_toy_rounded, color: Color(0xFF0165FB), size: 14)),
              ]),
              const SizedBox(height: 6),
              Text(report.aiReportOutput!, style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[700], height: 1.6), textAlign: TextAlign.right),
              const SizedBox(height: 10),
            ],
            if (report.doctorNote?.isNotEmpty == true) ...[
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('ملاحظة الطبيب', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.teal.shade700)),
                const SizedBox(width: 6),
                Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Colors.teal.withOpacity(.1), borderRadius: BorderRadius.circular(7)),
                    child: Icon(Icons.note_rounded, color: Colors.teal.shade600, size: 14)),
              ]),
              const SizedBox(height: 6),
              Text(report.doctorNote!, style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[700], height: 1.6), textAlign: TextAlign.right),
              const SizedBox(height: 10),
            ],
            if (report.img?.isNotEmpty == true) ...[
              ClipRRect(borderRadius: BorderRadius.circular(12),
                  child: Image.network(report.img!, width: double.infinity, height: 160, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(height: 60, color: Colors.grey.shade100,
                          child: Center(child: Icon(Icons.broken_image_rounded, color: Colors.grey.shade400))))),
              const SizedBox(height: 10),
            ],
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(_fmt(report.createdAt), style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[400])),
              const SizedBox(width: 4), Icon(Icons.access_time_rounded, size: 12, color: Colors.grey[400]),
            ]),
          ]),
        ),
      );
}