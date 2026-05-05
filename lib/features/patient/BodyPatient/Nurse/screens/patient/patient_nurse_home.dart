// lib/features/patient/BodyPatient/Nurse/screens/patient_nurse_home.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

import 'patient_bookings_screen.dart';
import 'patient_find_nurse_screen.dart';
import 'patient_search_nurse_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PatientNurseHome — Shell مع Bottom Nav
// ─────────────────────────────────────────────────────────────────────────────
class PatientNurseHome extends StatefulWidget {
  const PatientNurseHome({super.key});

  @override
  State<PatientNurseHome> createState() => _PatientNurseHomeState();
}

class _PatientNurseHomeState extends State<PatientNurseHome> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = const [
      _PatientHomeTab(),
      PatientBookingsScreen(),
      PatientSearchNurseScreen(),
      PatientFindNurseScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'الرئيسية',
                isActive: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
              ),
              _NavItem(
                icon: Icons.calendar_month_rounded,
                label: 'حجوزاتي',
                isActive: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
              ),
              _NavItem(
                icon: Icons.search_rounded,
                label: 'بحث',
                isActive: _currentIndex == 2,
                onTap: () => setState(() => _currentIndex = 2),
              ),
              _NavItem(
                icon: Icons.add_circle_rounded,
                label: 'احجز',
                isActive: _currentIndex == 3,
                onTap: () => setState(() => _currentIndex = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _NavItem
// ─────────────────────────────────────────────────────────────────────────────
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isActive
                  ? AppColors.primary
                  : AppColors.textGrey.withOpacity(0.45),
              size: 22,
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.cairo(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PatientHomeTab — الداشبورد الرئيسي ✅ متكامل مع الـ API
// ─────────────────────────────────────────────────────────────────────────────
class _PatientHomeTab extends StatefulWidget {
  const _PatientHomeTab();

  @override
  State<_PatientHomeTab> createState() => _PatientHomeTabState();
}

class _PatientHomeTabState extends State<_PatientHomeTab>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _bookings = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMsg = '';

  // ── Stats محسوبة من GET /api/Patient/Get-patient-bookings-Nurse ──
  int get _pendingCount => _countByStatus('pending');
  int get _confirmedCount => _countByStatus('confirmed');
  int get _completedCount => _countByStatus('completed');
  int get _totalCount => _bookings.length;

  Map<String, dynamic>? get _activeBooking {
    try {
      return _bookings.firstWhere((b) {
        final s = (b['status'] ?? '').toString().toLowerCase();
        return s == 'pending' || s == 'confirmed';
      }) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ✅ GET /api/Patient/Get-patient-bookings-Nurse
  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMsg = '';
    });
    try {
      final data = await BookingApiService.getPatientBookings();
      if (!mounted) return;
      setState(() {
        _bookings = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        // ✅ FIX: استخدم pushAndRemoveUntil مع الصفحة مباشرة بدل route name
        _navigateToLogin();
        return;
      }
      setState(() {
        _hasError = true;
        _errorMsg = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ✅ FIX: دالة Navigation للـ Login بدون route name
  void _navigateToLogin() {
    // لو عندك LoginPage import، غيّر الاستيراد حسب مشروعك
    // مثال: Navigator.of(context).pushAndRemoveUntil(
    //   MaterialPageRoute(builder: (_) => const LoginPage()),
    //   (_) => false,
    // );
    // حالياً بنستخدم popUntil للرجوع للـ root
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  int _countByStatus(String status) => _bookings
      .where((b) =>
          (b['status'] ?? '').toString().toLowerCase() == status.toLowerCase())
      .length;

  void _goToTab(int index) {
    final state = context.findAncestorStateOfType<_PatientNurseHomeState>();
    state?.setState(() => state._currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Stats
                  if (!_isLoading && !_hasError) _buildStatsRow(),
                  if (!_isLoading && !_hasError) const SizedBox(height: 24),

                  // Active Booking Banner
                  if (!_isLoading && !_hasError && _activeBooking != null) ...[
                    _buildActiveBookingBanner(_activeBooking!),
                    const SizedBox(height: 24),
                  ],

                  // Quick Actions
                  _buildQuickActions(),
                  const SizedBox(height: 28),

                  // How It Works (لو مفيش حجوزات)
                  if (!_isLoading && !_hasError && _totalCount == 0) ...[
                    _buildHowItWorksSection(),
                    const SizedBox(height: 28),
                  ],

                  // Recent Bookings
                  _buildRecentBookingsSection(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── AppBar ──────────────────────────────────────────────────
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppColors.primary,
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: _buildHeaderBackground(),
      ),
      title: Text(
        'Medix Care',
        style: GoogleFonts.cairo(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 20,
        ),
      ),
    );
  }

  Widget _buildHeaderBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.medical_services_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أهلاً بك 👋',
                          style: GoogleFonts.cairo(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'خدمة التمريض المنزلي',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!_isLoading && _totalCount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'لديك $_totalCount حجز مسجّل',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats Row ──────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.pending_actions_rounded,
            label: 'معلقة',
            value: '$_pendingCount',
            color: AppColors.warning,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_rounded,
            label: 'مؤكدة',
            value: '$_confirmedCount',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.task_alt_rounded,
            label: 'مكتملة',
            value: '$_completedCount',
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  // ── Active Booking Banner ──────────────────────────────────
  Widget _buildActiveBookingBanner(Map<String, dynamic> booking) {
    final status = (booking['status'] ?? 'pending').toString().toLowerCase();
    final isPending = status == 'pending';
    final color = isPending ? AppColors.warning : AppColors.primary;
    final id = booking['id'] ?? booking['bookingID'] ?? '';
    final shortId =
        id.toString().length > 8 ? id.toString().substring(0, 8) : id;

    return GestureDetector(
      onTap: () => _goToTab(1),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isPending
                    ? Icons.pending_actions_rounded
                    : Icons.check_circle_rounded,
                color: color,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isPending ? 'حجز معلق' : 'حجز مؤكد',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '#$shortId',
                          style: GoogleFonts.cairo(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isPending
                        ? 'في انتظار تأكيد الممرض/ة'
                        : 'الممرض/ة سيزورك قريباً',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  if ((booking['address'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            size: 12, color: color.withOpacity(0.7)),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${booking['address'] ?? ''}, ${booking['city'] ?? ''}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textGrey,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }

  // ── Quick Actions ──────────────────────────────────────────
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الإجراءات السريعة',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                icon: Icons.search_rounded,
                label: 'ابحث عن ممرض/ة',
                sublabel: 'عرض الممرضين المتاحين',
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                onTap: () => _goToTab(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionCard(
                icon: Icons.calendar_today_rounded,
                label: 'حجوزاتي',
                sublabel: '$_totalCount حجز مسجّل',
                gradient: LinearGradient(
                  colors: [
                    AppColors.success.withOpacity(0.85),
                    AppColors.success,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                onTap: () => _goToTab(1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // زر الحجز بـ ID
        GestureDetector(
          onTap: () => _goToTab(3),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: AppColors.primary.withOpacity(0.2), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_add_alt_1_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'احجز بـ ID الممرض/ة',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        'أدخل الـ ID مباشرة لإرسال طلب الحجز',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: AppColors.textGrey),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── How It Works ────────────────────────────────────────────
  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'كيف تحجز ممرض/ة؟',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        _HowItWorksCard(
          steps: const [
            _StepData(
              icon: Icons.search_rounded,
              title: 'ابحث عن ممرض/ة',
              subtitle: 'استخدم البحث للعثور على ممرض/ة مناسب',
              color: AppColors.primary,
            ),
            _StepData(
              icon: Icons.send_rounded,
              title: 'أرسل طلب الحجز',
              subtitle: 'اختر الممرض/ة وأرسل طلب الحجز فوراً',
              color: AppColors.accent,
            ),
            _StepData(
              icon: Icons.hourglass_top_rounded,
              title: 'انتظر التأكيد',
              subtitle: 'الممرض/ة يؤكد الطلب ويحدد موعد الزيارة',
              color: AppColors.warning,
            ),
            _StepData(
              icon: Icons.home_rounded,
              title: 'استقبل الزيارة',
              subtitle: 'الممرض/ة يزورك ويقدم الخدمة المطلوبة',
              color: AppColors.success,
            ),
          ],
        ),
      ],
    );
  }

  // ── Recent Bookings ─────────────────────────────────────────
  Widget _buildRecentBookingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'آخر الحجوزات',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: AppColors.textDark,
              ),
            ),
            if (_totalCount > 3)
              GestureDetector(
                onTap: () => _goToTab(1),
                child: Text(
                  'عرض الكل ($_totalCount)',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: LoadingWidget(),
          )
        else if (_hasError)
          _ErrorCard(onRetry: _load)
        else if (_bookings.isEmpty)
          _EmptyBookingsCard(onBook: () => _goToTab(2))
        else
          ..._buildRecentBookingCards(),
      ],
    );
  }

  List<Widget> _buildRecentBookingCards() {
    final recent = _bookings.take(3).toList();
    return recent.map((b) {
      final id = b['id'] ?? b['bookingID'] ?? '';
      final shortId =
          id.toString().length > 8 ? id.toString().substring(0, 8) : id;
      final status = (b['status'] ?? 'Pending').toString();

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: BookingCard(
          title: 'حجز #$shortId',
          address: b['address'] ?? '',
          city: b['city'] ?? '',
          governorate: b['governorate'] ?? '',
          date: b['requestDate'] ?? '',
          status: status,
        ),
      );
    }).toList();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable Widgets
// ─────────────────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Gradient gradient;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: GoogleFonts.cairo(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  final List<_StepData> steps;
  const _HowItWorksCard({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: steps.asMap().entries.map((entry) {
          final i = entry.key;
          final step = entry.value;
          return Column(
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: step.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(step.icon, color: step.color, size: 22),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: step.color,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.title,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textDark,
                            )),
                        Text(step.subtitle,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textGrey,
                              height: 1.4,
                            )),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < steps.length - 1)
                Padding(
                  padding:
                      const EdgeInsets.only(left: 21, top: 4, bottom: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 2,
                        height: 20,
                        decoration: BoxDecoration(
                          color: steps[i + 1].color.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EmptyBookingsCard extends StatelessWidget {
  final VoidCallback onBook;
  const _EmptyBookingsCard({required this.onBook});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.medical_services_outlined,
                color: AppColors.primary, size: 34),
          ),
          const SizedBox(height: 16),
          Text('لا توجد حجوزات بعد',
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.textDark)),
          const SizedBox(height: 6),
          Text('ابدأ باحجز ممرض/ة الآن',
              style: GoogleFonts.cairo(
                  fontSize: 13, color: AppColors.textGrey, height: 1.5),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onBook,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 6),
                  Text('ابحث عن ممرض/ة',
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorCard({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded,
              color: AppColors.error.withOpacity(0.6), size: 40),
          const SizedBox(height: 12),
          Text('تعذّر تحميل الحجوزات',
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, color: AppColors.error, size: 18),
                  const SizedBox(width: 6),
                  Text('إعادة المحاولة',
                      style: GoogleFonts.cairo(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _StepData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}