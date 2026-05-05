// lib/features/patient/BodyPatient/Nurse/screens/nurse_bookings_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class NurseBookingsScreen extends StatefulWidget {
  const NurseBookingsScreen({super.key});

  @override
  State<NurseBookingsScreen> createState() => _NurseBookingsScreenState();
}

class _NurseBookingsScreenState extends State<NurseBookingsScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'إدارة الحجوزات',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            fontSize: 20,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor:           AppColors.primary,
              unselectedLabelColor: AppColors.textGrey,
              indicatorColor:       AppColors.primary,
              indicatorWeight: 3,
              labelStyle: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700, fontSize: 13),
              unselectedLabelStyle: GoogleFonts.cairo(
                  fontWeight: FontWeight.w500, fontSize: 13),
              tabs: const [
                Tab(text: 'معلقة'),
                Tab(text: 'مؤكدة'),
                Tab(text: 'مكتملة'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _BookingsTab(type: _BookingType.pending),
          _BookingsTab(type: _BookingType.confirmed),
          _BookingsTab(type: _BookingType.completed),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
enum _BookingType { pending, confirmed, completed }

class _BookingsTab extends StatefulWidget {
  final _BookingType type;
  const _BookingsTab({required this.type});

  @override
  State<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<_BookingsTab>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _bookings = [];
  bool _isLoading = true;
  String? _error;
  // map لتتبع الـ loading state لكل booking
  final Set<String> _loadingIds = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = switch (widget.type) {
        _BookingType.pending   => await BookingApiService.getNursePendingBookings(),
        _BookingType.confirmed => await BookingApiService.getNurseConfirmedBookings(),
        _BookingType.completed => await BookingApiService.getNurseCompletedBookings(),
      };
      if (!mounted) return;
      setState(() { _bookings = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        // ✅ FIX: بدل '/login'
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error     = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String get _emptyMsg => switch (widget.type) {
        _BookingType.pending   => 'لا توجد طلبات معلقة',
        _BookingType.confirmed => 'لا توجد حجوزات مؤكدة',
        _BookingType.completed => 'لا توجد حجوزات مكتملة',
      };

  // ✅ PUT /api/Nurse/UpdateBookingStatus → Confirmed
  Future<void> _confirmBooking(String bookingId, String patientName) async {
    // تأكيد أولاً
    final confirmed = await _showActionDialog(
      title:   'تأكيد الحجز',
      content: 'هل تريد تأكيد طلب الحجز من $patientName؟',
      actionLabel: 'تأكيد',
      actionColor: AppColors.primary,
    );
    if (!confirmed) return;

    setState(() => _loadingIds.add(bookingId));
    try {
      final ok = await BookingApiService.updateBookingStatus(bookingId, 'Confirmed');
      if (!mounted) return;
      _snack(
        ok ? 'تم تأكيد الحجز بنجاح ✓' : 'فشل التأكيد',
        ok ? AppColors.success : AppColors.error,
      );
      if (ok) _load();
    } catch (e) {
      if (!mounted) return;
      _snack('حدث خطأ: ${e.toString().replaceAll('Exception: ', '')}',
          AppColors.error);
    } finally {
      if (mounted) setState(() => _loadingIds.remove(bookingId));
    }
  }

  // ✅ PUT /api/Nurse/booking-complete/{bookingId}
  Future<void> _completeBooking(String bookingId, String patientName) async {
    final confirmed = await _showActionDialog(
      title:   'إنهاء الزيارة',
      content: 'هل اكتملت الزيارة لـ $patientName؟',
      actionLabel: 'نعم، اكتملت',
      actionColor: AppColors.success,
    );
    if (!confirmed) return;

    setState(() => _loadingIds.add(bookingId));
    try {
      final ok = await BookingApiService.completeBooking(bookingId);
      if (!mounted) return;
      _snack(
        ok ? 'تم إنهاء الزيارة بنجاح ✓' : 'فشل الإنهاء',
        ok ? AppColors.success : AppColors.error,
      );
      if (ok) _load();
    } catch (e) {
      if (!mounted) return;
      _snack('حدث خطأ: ${e.toString().replaceAll('Exception: ', '')}',
          AppColors.error);
    } finally {
      if (mounted) setState(() => _loadingIds.remove(bookingId));
    }
  }

  Future<bool> _showActionDialog({
    required String title,
    required String content,
    required String actionLabel,
    required Color actionColor,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(title,
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
            content: Text(content,
                style: GoogleFonts.cairo(
                    fontSize: 14, color: AppColors.textGrey),
                textAlign: TextAlign.center),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.textGrey)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(actionLabel,
                    style: GoogleFonts.cairo(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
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

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) return const LoadingWidget();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    if (_bookings.isEmpty) {
      return EmptyState(message: _emptyMsg, icon: Icons.calendar_today_rounded);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _bookings.length,
        itemBuilder: (ctx, i) {
          final b = _bookings[i] as Map<String, dynamic>;
          final bookingId   = (b['bookingID'] ?? b['id'] ?? '').toString();
          final patientName = b['patientName']?.toString() ?? 'مريض';
          final isLoading   = _loadingIds.contains(bookingId);

          List<Widget> actions = [];

          if (widget.type == _BookingType.pending) {
            // ✅ PUT /api/Nurse/UpdateBookingStatus → Confirmed
            actions = [
              isLoading
                  ? _LoadingAction()
                  : ActionBtn(
                      label: 'تأكيد الحجز',
                      color: AppColors.primary,
                      icon:  Icons.check_rounded,
                      onTap: () => _confirmBooking(bookingId, patientName),
                    ),
            ];
          } else if (widget.type == _BookingType.confirmed) {
            // ✅ PUT /api/Nurse/booking-complete/{bookingId}
            actions = [
              isLoading
                  ? _LoadingAction()
                  : ActionBtn(
                      label: 'إنهاء الزيارة',
                      color: AppColors.success,
                      icon:  Icons.task_alt_rounded,
                      onTap: () => _completeBooking(bookingId, patientName),
                    ),
            ];
          }

          return BookingCard(
            title:       patientName,
            address:     b['address']      ?? '',
            city:        b['city']         ?? '',
            governorate: b['governorate']  ?? '',
            date:        b['requestDate']  ?? '',
            status:      switch (widget.type) {
              _BookingType.pending   => 'Pending',
              _BookingType.confirmed => 'Confirmed',
              _BookingType.completed => 'Completed',
            },
            age:     b['age']?.toString(),
            email:   b['patientEmail']?.toString(),
            actions: actions,
          );
        },
      ),
    );
  }
}

// ── Loading placeholder للأكشن ────────────────────────────
class _LoadingAction extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.divider,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
              color: AppColors.primary, strokeWidth: 2),
        ),
      ),
    );
  }
}