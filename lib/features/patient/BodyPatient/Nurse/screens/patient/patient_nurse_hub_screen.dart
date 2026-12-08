// lib/features/patient/BodyPatient/Nurse/screens/patient/patient_nurse_hub_screen.dart
//
// ✅ ده الملف الجديد اللي بيدمج:
//    - PatientNurseDetailsScreen (تفاصيل الممرض/ة + الحجز)
//    - PatientNurseBookingsScreen (مواعيدي)
//    [ تقاريري ]  [ مواعيدي ]  [ حجز موعد ]
// وبينهم تقدر تمرر (swipe) لأننا مستخدمين TabController + TabBarView
// اللي بتدعم السحب افتراضيًا، وكمان اللي بتضغط على التاب نفسه بيتنقل بسلاسة.
//
// طريقة الاستخدام بدل الشاشتين القديمتين:
//   Navigator.push(context, MaterialPageRoute(
//     builder: (_) => PatientNurseHubScreen(nurseId: nurseId),
//   ));
//
// تقدر كمان تفتحها على تاب معين مباشرة (مثلاً تاب "مواعيدي") باستخدام:
//   PatientNurseHubScreen(nurseId: nurseId, initialTabIndex: 1)
//
// ملحوظة: الملفين القدام (patient_nurse_details_screen.dart و
// patient_nurse_bookings_screen.dart) تقدر تسيبهم لو بتستخدمهم في أماكن تانية،
// أو تمسحهم وتوجّه كل الأماكن اللي كانت بتفتحهم على الشاشة الجديدة دي.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/patient/patient_nurse_constants.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class PatientNurseHubScreen extends StatefulWidget {
  final String nurseId;

  /// 0 = تقاريري, 1 = مواعيدي, 2 = حجز موعد
  final int initialTabIndex;

  const PatientNurseHubScreen({
    super.key,
    required this.nurseId,
    this.initialTabIndex = 1,
  });

  @override
  State<PatientNurseHubScreen> createState() => _PatientNurseHubScreenState();
}

class _PatientNurseHubScreenState extends State<PatientNurseHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── بيانات الممرض/ة ──
  Map<String, dynamic>? _nurse;
  bool _isLoadingNurse = true;
  String? _nurseError;

  // ── الخدمات الحقيقية (لتاب الحجز) ──
  List<Map<String, dynamic>> _allServices = [];
  bool _servicesLoading = true;

  // ── الحجوزات (لتاب مواعيدي) ──
  List<Map<String, dynamic>> _bookings = [];
  bool _isLoadingBookings = true;
  String? _bookingsError;
  final Map<String, String> _nurseNames = {};

  // ── فورم الحجز (لتاب حجز موعد) ──
  final _detailsController = TextEditingController();
  final _noteController = TextEditingController();
  bool _useMyAddress = true;
  final Map<String, String> _selectedServices = {}; // id -> arabicName
  bool _isBooking = false;
  String? _bookingErrorText;

  static const Map<String, String> _serviceArabicNames = {
    'Blood Pressure Monitoring': 'قياس ومتابعة ضغط الدم',
    'Wound Care & Dressing': 'العناية بالجروح وتغيير الضمادات',
    'Injection Administration': 'إعطاء الحقن',
    'Catheter Care': 'العناية بالقسطرة البولية',
    'Post-Operative Care': 'رعاية ما بعد العمليات',
    'Elderly Care': 'رعاية كبار السن',
    'Physical Therapy Assistance': 'المساعدة في العلاج الطبيعي',
    'IV Therapy': 'العلاج الوريدي (IV Therapy)',
    'Diabetes Management': 'متابعة مرضى السكري',
    'Vital Signs Monitoring': 'متابعة العلامات الحيوية',
    'Feeding Tube Care': 'العناية بأنبوب التغذية',
    'Newborn Care': 'رعاية حديثي الولادة',
  };

  String _arabicServiceName(String raw) => _serviceArabicNames[raw] ?? raw;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );
    _loadNurse();
    _loadServices();
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _detailsController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // ══════════════════════ Loading ══════════════════════

  Future<void> _loadNurse() async {
    setState(() {
      _isLoadingNurse = true;
      _nurseError = null;
    });
    try {
      final data = await BookingApiService.getNurseDetailsById(widget.nurseId);
      if (!mounted) return;
      setState(() {
        _nurse = data;
        _isLoadingNurse = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _nurseError = e.toString().replaceAll('Exception: ', '');
        _isLoadingNurse = false;
      });
    }
  }

  Future<void> _loadServices() async {
    setState(() => _servicesLoading = true);
    try {
      final services = await BookingApiService.getAllServicesPatient();
      if (!mounted) return;
      setState(() {
        _allServices = services;
        _servicesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _allServices = [];
        _servicesLoading = false;
      });
    }
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoadingBookings = true;
      _bookingsError = null;
    });
    try {
      final raw = await BookingApiService.getPatientBookings();
      final list = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((b) => b['isDeleted'] != true)
          .toList();

      list.sort((a, b) {
        final da = DateTime.tryParse(a['requestDate']?.toString() ?? '') ?? DateTime(2000);
        final db = DateTime.tryParse(b['requestDate']?.toString() ?? '') ?? DateTime(2000);
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _bookings = list;
        _isLoadingBookings = false;
      });

      _loadNurseNames(list);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bookingsError = e.toString().replaceAll('Exception: ', '');
        _isLoadingBookings = false;
      });
    }
  }

  Future<void> _loadNurseNames(List<Map<String, dynamic>> bookings) async {
    final ids = bookings
        .map((b) => (b['nurseId'] ?? '').toString().trim())
        .where((id) =>
            id.isNotEmpty && id.toLowerCase() != 'null' && !_nurseNames.containsKey(id))
        .toSet();

    if (ids.isEmpty) return;

    await Future.wait(ids.map((id) async {
      try {
        final data = await BookingApiService.getNurseDetailsById(id);
        final name = (data?['fullName']?.toString().isNotEmpty == true
                ? data!['fullName']
                : data?['userName'])
            ?.toString();
        _nurseNames[id] = (name != null && name.isNotEmpty) ? name : 'ممرض/ة';
      } catch (_) {
        _nurseNames[id] = 'ممرض/ة';
      }
    }));

    if (mounted) setState(() {});
  }

  String _nurseNameFor(Map<String, dynamic> b) {
    final id = (b['nurseId'] ?? '').toString().trim();
    if (id.isEmpty || id.toLowerCase() == 'null') return 'ممرض/ة';
    return _nurseNames[id] ?? '...جارِ التحميل';
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ══════════════════════ Booking submit ══════════════════════

  Future<void> _submitBooking() async {
    if (_selectedServices.isEmpty) {
      setState(() => _bookingErrorText = 'من فضلك اختر خدمة واحدة على الأقل');
      return;
    }
    if (!_useMyAddress && _noteController.text.trim().isEmpty) {
      setState(() => _bookingErrorText = 'من فضلك اكتب ملاحظة العنوان');
      return;
    }

    final buffer = StringBuffer('الخدمات المطلوبة: ${_selectedServices.values.join('، ')}');
    if (_detailsController.text.trim().isNotEmpty) {
      buffer.write(' - ملاحظات: ${_detailsController.text.trim()}');
    }

    setState(() {
      _isBooking = true;
      _bookingErrorText = null;
    });
    try {
      final result = await BookingApiService.bookNurse(
        widget.nurseId,
        bookDetails: buffer.toString(),
        addressNote: (!_useMyAddress && _noteController.text.trim().isNotEmpty)
            ? _noteController.text.trim()
            : null,
      );
      if (!mounted) return;
      final ok = result['success'] == true;
      _snack(result['message']?.toString() ?? '', ok ? AppColors.success : AppColors.error);

      if (ok) {
        setState(() {
          _selectedServices.clear();
          _detailsController.clear();
          _noteController.clear();
          _useMyAddress = true;
        });
        await _loadBookings();
        if (!mounted) return;
        _tabController.animateTo(1); // روح لتاب "مواعيدي" بعد نجاح الحجز
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      _snack('حدث خطأ: ${msg.replaceAll('Exception: ', '')}', AppColors.error);
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  // ══════════════════════ Build ══════════════════════

  @override
  Widget build(BuildContext context) {
    final n = _nurse ?? {};
    final fullName = n['fullName']?.toString() ?? '';
    final userName = n['userName']?.toString() ?? '';
    final gender = n['gender']?.toString() ?? '';
    final img = n['img']?.toString() ?? '';
    final gov = n['governorate']?.toString() ?? '';
    final city = n['city']?.toString() ?? '';
    final rating = (n['rattingAverage'] as num?)?.toDouble() ?? 0.0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          _buildHeader(
            fullName: fullName,
            userName: userName,
            gender: gender,
            img: img,
            location: city.isNotEmpty ? city : gov,
            rating: rating,
          ),
          Expanded(
            child: _isLoadingNurse
                ? const LoadingWidget()
                : _nurseError != null
                    ? ErrorState(message: _nurseError!, onRetry: _loadNurse)
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildReportsTab(),
                          _buildAppointmentsTab(),
                          _buildBookingTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  // ── الهيدر الأزرق زي الصورة: صورة + اسم + يوزر نيم + محافظة + تقييم + التابات ──
  Widget _buildHeader({
    required String fullName,
    required String userName,
    required String gender,
    required String img,
    required String location,
    required double rating,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 18),
                ),
                const Spacer(),
              ],
            ),
            CircleAvatar(
              radius: 34,
              backgroundColor: Colors.white.withOpacity(0.2),
              backgroundImage: img.isNotEmpty ? NetworkImage(img) : null,
              child: img.isEmpty
                  ? Icon(
                      gender.toLowerCase() == 'female'
                          ? Icons.woman_rounded
                          : Icons.man_rounded,
                      color: Colors.white,
                      size: 34,
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              fullName.isNotEmpty ? fullName : (userName.isNotEmpty ? userName : 'ممرض/ة'),
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17),
            ),
            if (userName.isNotEmpty)
              Text('@$userName',
                  style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (location.isNotEmpty) ...[
                  const Icon(Icons.location_on_rounded, color: Colors.white70, size: 14),
                  const SizedBox(width: 3),
                  Text(location,
                      style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12)),
                  const SizedBox(width: 14),
                ],
                const Icon(Icons.star_rounded, color: AppColors.warning, size: 16),
                const SizedBox(width: 3),
                Text(rating.toStringAsFixed(1),
                    style: GoogleFonts.cairo(
                        color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 16),
            _buildSegmentedTabBar(),
          ],
        ),
      ),
    );
  }

  // ── الشريط اللي بيقسم بين تقاريري / مواعيدي / حجز موعد (اللي بينهم تعمل swipe) ──
  Widget _buildSegmentedTabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        splashBorderRadius: BorderRadius.circular(12),
        labelColor: AppColors.primary,
        unselectedLabelColor: Colors.white,
        labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 13),
        tabs: const [
          Tab(text: 'تقاريري'),
          Tab(text: 'مواعيدي'),
          Tab(text: 'حجز موعد'),
        ],
      ),
    );
  }

  // ══════════════════════ تاب: تقاريري ══════════════════════

  Widget _buildReportsTab() {
    // ملحوظة: لسه معندناش API خاص بالتقارير في BookingApiService.
    // الحالة دي placeholder بمعنى "لا توجد تقارير حتى الآن" لحد ما الـ API يتوصل.
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        Icon(Icons.description_outlined, size: 64, color: AppColors.textGrey.withOpacity(0.5)),
        const SizedBox(height: 12),
        Center(
          child: Text('لا توجد تقارير حتى الآن',
              style: GoogleFonts.cairo(color: AppColors.textGrey, fontSize: 13)),
        ),
      ],
    );
  }

  // ══════════════════════ تاب: مواعيدي ══════════════════════

  Widget _buildAppointmentsTab() {
    if (_isLoadingBookings) return const LoadingWidget();
    if (_bookingsError != null) {
      return ErrorState(message: _bookingsError!, onRetry: _loadBookings);
    }
    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: _bookings.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 100),
                Icon(Icons.event_busy_rounded,
                    size: 64, color: AppColors.textGrey.withOpacity(0.5)),
                const SizedBox(height: 12),
                Center(
                  child: Text('لا يوجد حجوزات حتى الآن',
                      style: GoogleFonts.cairo(color: AppColors.textGrey, fontSize: 13)),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _bookings.length,
              itemBuilder: (context, i) {
                final b = _bookings[i];
                return _BookingCard(booking: b, nurseName: _nurseNameFor(b));
              },
            ),
    );
  }

  // ══════════════════════ تاب: حجز موعد ══════════════════════

  Widget _buildBookingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('احجز موعد جديد',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 16),

          // ── العنوان ──
          Text('العنوان *',
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _addressChoiceChip(
                  label: 'عنواني المسجل',
                  selected: _useMyAddress,
                  onTap: () => setState(() {
                    _useMyAddress = true;
                    _bookingErrorText = null;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _addressChoiceChip(
                  label: 'عنوان آخر (ملاحظة)',
                  selected: !_useMyAddress,
                  onTap: () => setState(() {
                    _useMyAddress = false;
                    _bookingErrorText = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (!_useMyAddress) ...[
            Text('ملاحظة العنوان *',
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark)),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 2,
              style: GoogleFonts.cairo(fontSize: 13),
              onChanged: (_) => setState(() => _bookingErrorText = null),
              decoration: InputDecoration(
                hintText: 'مثال: الدور التالت شقة يمين، جنب صيدلية...',
                hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // ── الخدمات ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('الخدمات المطلوبة * (اختر خدمة واحدة على الأقل)',
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark)),
              if (_selectedServices.isNotEmpty)
                Text('${_selectedServices.length} مختارة',
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),

          if (_servicesLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            )
          else if (_allServices.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تعذر تحميل قائمة الخدمات',
                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.error)),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _loadServices,
                  child: Text('إعادة المحاولة',
                      style: GoogleFonts.cairo(
                          fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ],
            )
          else
            Container(
              constraints: const BoxConstraints(maxHeight: 280),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Scrollbar(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: _allServices.map((s) {
                    final id = (s['id'] ?? '').toString();
                    final rawName = (s['name'] ?? '').toString();
                    final arabicName = _arabicServiceName(rawName);
                    final checked = _selectedServices.containsKey(id);
                    return CheckboxListTile(
                      value: checked,
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _selectedServices[id] = arabicName;
                        } else {
                          _selectedServices.remove(id);
                        }
                        _bookingErrorText = null;
                      }),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.primary,
                      dense: true,
                      title: Text(arabicName,
                          style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600)),
                    );
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 14),

          Text('ملاحظات إضافية (اختياري)',
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _detailsController,
            maxLines: 3,
            style: GoogleFonts.cairo(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'أي تفاصيل إضافية تحب تضيفها...',
              hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),

          if (_bookingErrorText != null) ...[
            const SizedBox(height: 10),
            Text(_bookingErrorText!,
                style: GoogleFonts.cairo(
                    fontSize: 12, color: AppColors.error, fontWeight: FontWeight.w700)),
          ],

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isBooking ? null : _submitBooking,
              icon: _isBooking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _isBooking ? 'جارِ الإرسال...' : 'تأكيد الحجز',
                style: GoogleFonts.cairo(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.divider,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addressChoiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider, width: 1.3),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.primary : AppColors.textGrey,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════ Status helpers ══════════════════════

class _StatusMeta {
  final String label;
  final Color bg;
  final Color fg;
  const _StatusMeta(this.label, this.bg, this.fg);
}

_StatusMeta _statusMeta(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return _StatusMeta('قيد الانتظار', AppColors.warning.withOpacity(0.15), AppColors.warning);
    case 'confirmed':
      return _StatusMeta('مؤكد', AppColors.primary.withOpacity(0.12), AppColors.primary);
    case 'completed':
      return _StatusMeta('مكتمل', AppColors.success.withOpacity(0.15), AppColors.success);
    case 'cancelled':
      return _StatusMeta('ملغي', AppColors.error.withOpacity(0.12), AppColors.error);
    default:
      return _StatusMeta(status.isEmpty ? '—' : status, AppColors.divider, AppColors.textGrey);
  }
}

String _formatDate(DateTime dt) {
  return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

String _formatTime(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final period = dt.hour < 12 ? 'ص' : 'م';
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m $period';
}

// ══════════════════════ كارت الحجز (زي التصميم في الصورة) ══════════════════════

class _BookingCard extends StatefulWidget {
  final Map<String, dynamic> booking;
  final String nurseName;
  const _BookingCard({required this.booking, required this.nurseName});

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  int _stars = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;
  bool _submitted = false;

  static const _ratingWords = ['One', 'Two', 'Three', 'Four', 'Five'];

  String get _targetId => (widget.booking['nurseId'] ?? '').toString().trim();

  Future<void> _submitRating() async {
    if (_stars == 0) {
      _snack('من فضلك اختر تقييم بالنجوم أولاً', AppColors.error);
      return;
    }
    if (_targetId.isEmpty || _targetId.toLowerCase() == 'null') {
      _snack('تعذر تحديد الممرض/ة لهذا الحجز', AppColors.error);
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final rateResult = await BookingApiService.makingRate(
        targetId: _targetId,
        rating: _ratingWords[_stars - 1],
      );
      if (_commentController.text.trim().isNotEmpty) {
        await BookingApiService.makingComment(
          targetId: _targetId,
          comment: _commentController.text.trim(),
        );
      }
      if (!mounted) return;
      final ok = rateResult['success'] == true;
      _snack(rateResult['message']?.toString() ?? 'تم إرسال التقييم',
          ok ? AppColors.success : AppColors.error);
      if (ok) setState(() => _submitted = true);
    } catch (e) {
      if (!mounted) return;
      _snack('حدث خطأ: ${e.toString().replaceAll('Exception: ', '')}', AppColors.error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final status = (b['status'] ?? '').toString();
    final meta = _statusMeta(status);
    final isCompleted = status.toLowerCase() == 'completed';

    final requestDate = DateTime.tryParse(b['requestDate']?.toString() ?? '');
    final dateStr = requestDate != null ? _formatDate(requestDate) : '—';
    final timeStr = requestDate != null ? _formatTime(requestDate) : '—';

    final bookDetails = (b['bookDetails'] ?? '').toString();
    final address = (b['address'] ?? '').toString();
    final addressNote = (b['addressNote'] ?? '').toString();
    final city = (b['city'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.06), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('زيارة منزلية',
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w700)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: meta.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(meta.label,
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: meta.fg, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _infoRow(Icons.person_rounded, 'الممرض/ة', widget.nurseName),
          _infoRow(Icons.calendar_month_rounded, 'التاريخ', dateStr),
          _infoRow(Icons.access_time_rounded, 'الوقت', timeStr),
          if (city.isNotEmpty) _infoRow(Icons.location_city_rounded, 'المدينة', city),
          if (address.isNotEmpty) _infoRow(Icons.home_rounded, 'العنوان', address),
          if (addressNote.isNotEmpty) _infoRow(Icons.edit_note_rounded, 'ملاحظة العنوان', addressNote),
          if (bookDetails.isNotEmpty) _infoRow(Icons.list_alt_rounded, 'تفاصيل الطلب', bookDetails),

          if (isCompleted) ...[
            const Divider(height: 26, color: AppColors.divider),
            if (_submitted)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                    const SizedBox(width: 6),
                    Text('تم إرسال تقييمك، شكرًا لك',
                        style: GoogleFonts.cairo(
                            fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w700)),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.success.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle_outline_rounded,
                                color: AppColors.success, size: 18),
                            const SizedBox(width: 6),
                            Text('تم إتمام الزيارة بنجاح',
                                style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('قيّم الممرض/ة وترك تعليق',
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textDark)),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(5, (i) {
                        final filled = i < _stars;
                        return IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _stars = i + 1),
                          icon: Icon(
                            filled ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppColors.warning,
                            size: 28,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _commentController,
                      maxLines: 2,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'اكتب تعليقك (اختياري)...',
                        hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submitRating,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.rate_review_rounded, size: 18),
                        label: Text(
                          _isSubmitting ? 'جارِ الإرسال...' : 'إرسال التقييم والتعليق',
                          style: GoogleFonts.cairo(
                              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Text('$label: ',
              style: GoogleFonts.cairo(
                  fontSize: 12, color: AppColors.textGrey, fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(value,
                style: GoogleFonts.cairo(
                    fontSize: 12, color: AppColors.textDark, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}