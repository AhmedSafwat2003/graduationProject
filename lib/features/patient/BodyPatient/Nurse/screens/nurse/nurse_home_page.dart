// lib/features/patient/BodyPatient/Nurse/screens/nurse_home_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

import 'nurse_bookings_screen.dart';
import 'nurse_profile_screen.dart';

class NurseHomePage extends StatefulWidget {
  const NurseHomePage({super.key});

  @override
  State<NurseHomePage> createState() => _NurseHomeState();
}

class _NurseHomeState extends State<NurseHomePage> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = const [
      _NurseHomeTab(),
      NurseBookingsScreen(),
      NurseProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            // ✅ FIX: استخدام Color() مباشرة بدل withOpacity على const
            color: const Color(0x140165FB),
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
                icon: Icons.dashboard_rounded,
                label: 'الرئيسية',
                isActive: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
              ),
              _NavItem(
                icon: Icons.calendar_month_rounded,
                label: 'الحجوزات',
                isActive: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'حسابي',
                isActive: _currentIndex == 2,
                onTap: () => setState(() => _currentIndex = 2),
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          // ✅ FIX: Color literal بدل withOpacity
          color: isActive ? const Color(0x1A0165FB) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isActive ? AppColors.primary : const Color(0x738A94A6),
              size: 22,
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.cairo(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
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
// _NurseHomeTab
// ─────────────────────────────────────────────────────────────────────────────
class _NurseHomeTab extends StatefulWidget {
  const _NurseHomeTab();

  @override
  State<_NurseHomeTab> createState() => _NurseHomeTabState();
}

class _NurseHomeTabState extends State<_NurseHomeTab>
    with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _profile;
  List<dynamic> _pendingBookings = [];
  int _confirmedCount = 0;
  int _completedCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      Map<String, dynamic>? profile;
      List<dynamic> pending = [];
      List<dynamic> confirmed = [];
      List<dynamic> completed = [];

      // 1. Profile
      try {
        profile = await BookingApiService.getNurseProfile();
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
          await _handleUnauthorized();
          return;
        }
        if (!mounted) return;
        setState(() {
          _error = 'فشل تحميل البروفايل';
          _isLoading = false;
        });
        return;
      }

      // 2-4. Bookings
      try {
        pending = await BookingApiService.getNursePendingBookings();
      } catch (e) {
        _checkUnauth(e);
      }

      try {
        confirmed = await BookingApiService.getNurseConfirmedBookings();
      } catch (e) {
        _checkUnauth(e);
      }

      try {
        completed = await BookingApiService.getNurseCompletedBookings();
      } catch (e) {
        _checkUnauth(e);
      }

      if (!mounted) return;
      setState(() {
        _profile = profile;
        // ✅ FIX: تأكد إن القوائم مش null
        _pendingBookings = pending;
        _confirmedCount = confirmed.length;
        _completedCount = completed.length;
        _isLoading = false;
      });
    } catch (e, stack) {
      debugPrint('_loadAll error: $e\n$stack');
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await _handleUnauthorized();
        return;
      }
      setState(() {
        _error = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _checkUnauth(Object e) {
    final msg = e.toString();
    if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
      _handleUnauthorized();
    }
  }

  Future<void> _handleUnauthorized() async {
    await BookingApiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _logout() async {
    await BookingApiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _confirmBooking(String bookingId) async {
    // ✅ FIX: تحقق إن bookingId مش فاضي
    if (bookingId.isEmpty) {
      _snack('معرّف الحجز غير صالح', AppColors.error);
      return;
    }
    try {
      final ok =
          await BookingApiService.updateBookingStatus(bookingId, 'Confirmed');
      if (!mounted) return;
      _snack(
        ok ? 'تم تأكيد الحجز ✓' : 'فشل التأكيد',
        ok ? AppColors.success : AppColors.error,
      );
      if (ok) _loadAll();
    } catch (e) {
      if (!mounted) return;
      _snack(
          'حدث خطأ: ${e.toString().replaceAll('Exception: ', '')}',
          AppColors.error);
    }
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

  void _goToTab(int index) {
    final state = context.findAncestorStateOfType<_NurseHomeState>();
    state?.setState(() => state._currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.bg, body: LoadingWidget());
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: ErrorState(message: _error!, onRetry: _loadAll),
      );
    }

    // ✅ FIX: استخدام null-safe access في كل مكان
    final name = (_profile?['fullName'] as String?) ?? 'الممرض/ة';
    final imgUrl = (_profile?['img'] as String?) ?? '';
    final rating =
        ((_profile?['rattingAverage']) as num?)?.toDouble() ?? 0.0;
    final price =
        ((_profile?['pricePerDay']) as num?)?.toDouble() ?? 0.0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeader(
              title: name,
              subtitle: 'أهلاً بك 👋',
              imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
              expandedHeight: 220,
              actions: [
                IconButton(
                  icon:
                      const Icon(Icons.logout_rounded, color: Colors.white),
                  onPressed: _logout,
                  tooltip: 'تسجيل الخروج',
                ),
              ],
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Quick Info
                  Row(
                    children: [
                      _InfoPill(
                        icon: Icons.star_rounded,
                        label: rating.toStringAsFixed(1),
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      if (price > 0)
                        _InfoPill(
                          icon: Icons.payments_rounded,
                          label: '${price.toStringAsFixed(0)} جنيه/يوم',
                          color: AppColors.success,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Stats
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.pending_actions_rounded,
                          label: 'معلقة',
                          value: '${_pendingBookings.length}',
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.check_circle_rounded,
                          label: 'مؤكدة',
                          value: '$_confirmedCount',
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.task_alt_rounded,
                          label: 'مكتملة',
                          value: '$_completedCount',
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // Quick Actions
                  _buildQuickActions(),
                  const SizedBox(height: 26),

                  // Pending Bookings
                  SectionTitle(
                    title: 'طلبات الحجز الجديدة',
                    count: _pendingBookings.length,
                  ),
                  const SizedBox(height: 14),

                  if (_pendingBookings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: EmptyState(
                        message:
                            'لا توجد طلبات جديدة الآن\nستظهر هنا عند وصول طلبات من المرضى',
                        icon: Icons.inbox_rounded,
                      ),
                    )
                  else
                    // ✅ FIX: تحقق من كل field قبل الاستخدام
                    ..._pendingBookings.map((b) {
                      if (b == null || b is! Map) return const SizedBox.shrink();

                      final booking = b as Map<String, dynamic>;
                      final id = (booking['bookingID'] ??
                              booking['id'] ??
                              '')
                          .toString();
                      final patientName =
                          (booking['patientName'] as String?) ?? 'مريض';
                      final address =
                          (booking['address'] as String?) ?? '';
                      final city = (booking['city'] as String?) ?? '';
                      final governorate =
                          (booking['governorate'] as String?) ?? '';
                      final requestDate =
                          (booking['requestDate'] as String?) ?? '';
                      final age = booking['age']?.toString();
                      final email =
                          booking['patientEmail']?.toString();

                      return BookingCard(
                        title: patientName,
                        address: address,
                        city: city,
                        governorate: governorate,
                        date: requestDate,
                        status: 'Pending',
                        age: age,
                        email: email,
                        actions: [
                          ActionBtn(
                            label: 'تأكيد الحجز',
                            color: AppColors.primary,
                            icon: Icons.check_rounded,
                            onTap: () => _showConfirmDialog(id, patientName),
                          ),
                        ],
                      );
                    }),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _QuickCard(
            icon: Icons.calendar_month_rounded,
            label: 'كل الحجوزات',
            sublabel: 'عرض وإدارة الحجوزات',
            color: AppColors.primary,
            onTap: () => _goToTab(1),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickCard(
            icon: Icons.person_rounded,
            label: 'بروفايلي',
            sublabel: 'عرض وتعديل البيانات',
            color: AppColors.accent,
            onTap: () => _goToTab(2),
          ),
        ),
      ],
    );
  }

  Future<void> _showConfirmDialog(
      String bookingId, String patientName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'تأكيد الحجز',
          style:
              GoogleFonts.cairo(fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0x120165FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      patientName,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'هل تريد تأكيد طلب الحجز من هذا المريض؟',
              style: GoogleFonts.cairo(
                  fontSize: 13, color: AppColors.textGrey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'رفض',
              style: GoogleFonts.cairo(
                  color: AppColors.error, fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'تأكيد',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) _confirmBooking(bookingId);
  }
}

// ─────────────────────────────────────────────────────────
// _InfoPill
// ─────────────────────────────────────────────────────────
class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoPill(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.cairo(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// _QuickCard
// ─────────────────────────────────────────────────────────
class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final VoidCallback onTap;

  const _QuickCard({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textDark),
                  ),
                  Text(
                    sublabel,
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}