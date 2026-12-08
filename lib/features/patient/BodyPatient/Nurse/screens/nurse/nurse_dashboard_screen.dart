import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/booking_api_service_nurse.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/nurse_profile_screen.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/nurse_services_screen.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/shared_widgets.dart';
class NurseDashboardScreen extends StatefulWidget {
  const NurseDashboardScreen({super.key});
  @override
  State<NurseDashboardScreen> createState() => _NurseDashboardScreenState();
}
class _NurseDashboardScreenState extends State<NurseDashboardScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [
    const _BookingsTab(),
    const NurseServicesScreen(),
    const _ReviewsTab(),
    const NurseProfileScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textGrey.withOpacity(0.6),
            selectedLabelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
            unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_rounded),
                activeIcon: Icon(Icons.dashboard_rounded, color: AppColors.primary),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assignment_rounded),
                activeIcon: Icon(Icons.assignment_rounded, color: AppColors.primary),
                label: 'خدماتي',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.rate_review_rounded),
                activeIcon: Icon(Icons.rate_review_rounded, color: AppColors.primary),
                label: 'الآراء',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                activeIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                label: 'حسابي',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────
// HOME / BOOKINGS SUB-TAB
// ─────────────────────────────────────────────────────────
class _BookingsTab extends StatefulWidget {
  const _BookingsTab();
  @override
  State<_BookingsTab> createState() => _BookingsTabState();
}
class _BookingsTabState extends State<_BookingsTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _pending = [];
  List<dynamic> _confirmed = [];
  List<dynamic> _completed = [];
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadBookings();
  }
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  Future<void> _loadBookings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        BookingApiServiceNurse.getPendingBookings(),
        BookingApiServiceNurse.getConfirmedBookings(),
        BookingApiServiceNurse.getCompletedBookings(),
      ]);
      if (!mounted) return;
      setState(() {
        _pending = results[0];
        _confirmed = results[1];
        _completed = results[2];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }
  Future<void> _acceptBooking(String bookingId) async {
    setState(() => _isProcessing = true);
    try {
      await BookingApiServiceNurse.updateBookingStatus(bookingId, "Confirmed");
      _showSuccess('تم قبول وتأكيد الطلب بنجاح');
      _loadBookings();
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isProcessing = false);
    }
  }
  Future<void> _completeBooking(String bookingId) async {
    setState(() => _isProcessing = true);
    try {
      await BookingApiServiceNurse.completeBooking(bookingId);
      _showSuccess('تم إكمال الخدمة بنجاح، شكراً لك!');
      _loadBookings();
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isProcessing = false);
    }
  }
  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: AppColors.success,
      ),
    );
  }
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: AppColors.error,
      ),
    );
  }
  String _formatDateTime(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return 'غير محدد';
    try {
      final dt = DateTime.parse(rawDate);
      final months = [
        'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
        'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
      ];
      final amPm = dt.hour >= 12 ? 'م' : 'ص';
      final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}، $hour:$minute $amPm';
    } catch (_) {
      return rawDate;
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'لوحة تحكم الحجوزات',
          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3.5,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12),
          tabs: [
            Tab(text: 'المعلقة (${_pending.length})'),
            Tab(text: 'المؤكدة (${_confirmed.length})'),
            Tab(text: 'المكتملة (${_completed.length})'),
          ],
        ),
      ),
      body: Stack(
        children: [
          _isLoading
              ? const LoadingWidget()
              : _error != null
                  ? ErrorState(message: _error!, onRetry: _loadBookings)
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildBookingList(_pending, isPending: true),
                        _buildBookingList(_confirmed, isConfirmed: true),
                        _buildBookingList(_completed, isCompleted: true),
                      ],
                    ),
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.2),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }
  Widget _buildBookingList(List<dynamic> list,
      {bool isPending = false, bool isConfirmed = false, bool isCompleted = false}) {
    if (list.isEmpty) {
      String title = '';
      String subtitle = '';
      IconData icon = Icons.bookmark_border_rounded;
      if (isPending) {
        title = 'لا يوجد طلبات معلقة';
        subtitle = 'ستظهر طلبات المرضى الجديدة هنا فور إرسالها.';
        icon = Icons.hourglass_empty_rounded;
      } else if (isConfirmed) {
        title = 'لا يوجد حجوزات مؤكدة';
        subtitle = 'الطلبات التي توافق عليها ستنتقل إلى هذه القائمة للبدء فيها.';
        icon = Icons.check_circle_outline_rounded;
      } else if (isCompleted) {
        title = 'السجل فارغ';
        subtitle = 'الحجوزات التي تنتهي منها بنجاح ستؤرشف هنا.';
        icon = Icons.history_rounded;
      }
      return EmptyStatetwo(title: title, subtitle: subtitle, icon: icon);
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadBookings,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final b = list[index];
          final bookingId = b['bookingID']?.toString() ?? '';
          final patientName =
              b['patientName']?.toString().replaceAll('_', ' ') ?? 'مريض بدون اسم';
          final age = b['age']?.toString() ?? 'غير محدد';
          final address = b['address']?.toString() ?? '';
          final city = b['city']?.toString() ?? '';
          final gov = b['governorate']?.toString() ?? '';
          final dateStr = _formatDateTime(b['requestDate']?.toString());
          final email = b['patientEmail']?.toString() ?? '';
          final details = b['bookDetails']?.toString() ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top header card
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: Text(
                          patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              patientName,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              'العمر: $age سنة',
                              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textGrey),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isPending
                              ? AppColors.warning.withOpacity(0.1)
                              : (isConfirmed
                                  ? AppColors.primary.withOpacity(0.1)
                                  : AppColors.success.withOpacity(0.1)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isPending ? 'معلق' : (isConfirmed ? 'مؤكد' : 'مكتمل'),
                          style: GoogleFonts.cairo(
                            color: isPending
                                ? AppColors.warning
                                : (isConfirmed ? AppColors.primary : AppColors.success),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),
                // Body details card
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildBookingDetailRow(
                          Icons.calendar_month_rounded, 'تاريخ الزيارة المطلوبة', dateStr),
                      const SizedBox(height: 10),
                      _buildBookingDetailRow(
                          Icons.location_on_rounded, 'العنوان للزيارة', '$gov، $city، $address'),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildBookingDetailRow(Icons.email_rounded, 'البريد الإلكتروني', email),
                      ],
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildBookingDetailRow(
                            Icons.description_rounded, 'تفاصيل الحالة الطبية', details),
                      ],
                    ],
                  ),
                ),
                // Actions buttons
                if (isPending || isConfirmed) ...[
                  const Divider(height: 1, color: AppColors.divider),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: isPending
                        ? Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _acceptBooking(bookingId),
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                  label: Text(
                                    'قبول وتأكيد الطلب',
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _completeBooking(bookingId),
                                  icon: const Icon(Icons.done_all_rounded, size: 18),
                                  label: Text(
                                    'تأكيد إتمام الزيارة',
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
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
        },
      ),
    );
  }
  Widget _buildBookingDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textDark),
              children: [
                TextSpan(
                    text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                TextSpan(text: value, style: const TextStyle(color: AppColors.textGrey)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
// ─────────────────────────────────────────────────────────
// REVIEWS / COMMENTS SUB-TAB
// ─────────────────────────────────────────────────────────
class _ReviewsTab extends StatefulWidget {
  const _ReviewsTab();
  @override
  State<_ReviewsTab> createState() => _ReviewsTabState();
}
class _ReviewsTabState extends State<_ReviewsTab> {
  List<dynamic> _comments = [];
  bool _isLoading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadComments();
  }
  Future<void> _loadComments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final profile = await BookingApiServiceNurse.getNurseProfile();
      final nurseId = profile['id']?.toString() ?? '';
      final commentsList = await BookingApiServiceNurse.getAllComments(nurseId);
      if (!mounted) return;
      setState(() {
        _comments = commentsList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'آراء وتقييمات المرضى',
          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _isLoading
          ? const LoadingWidget()
          : _error != null
              ? ErrorState(message: _error!, onRetry: _loadComments)
              : _buildCommentsList(),
    );
  }
  Widget _buildCommentsList() {
    if (_comments.isEmpty) {
      return const EmptyStatetwo(
        title: 'لا يوجد آراء للزيارات حالياً',
        subtitle: 'سيظهر هنا أي تعليق أو تقييم يتركه المرضى بعد إتمام الخدمة.',
        icon: Icons.rate_review_outlined,
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadComments,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _comments.length,
        itemBuilder: (context, index) {
          final c = _comments[index];
          final patientName =
              c['patientName']?.toString().replaceAll('_', ' ') ?? 'مريض مجهول الهوية';
          final commentText = c['comment']?.toString() ?? '';
          final dateStr = c['createdAt']?.toString() ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      patientName,
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (dateStr.isNotEmpty)
                      Text(
                        dateStr.split('T')[0],
                        style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textGrey),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 10),
                Text(
                  commentText.isNotEmpty
                      ? commentText
                      : 'قام المريض بإتمام الزيارة ووضع تقييم إيجابي بدون تعليق.',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textGrey,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}