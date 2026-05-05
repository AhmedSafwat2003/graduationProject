// lib/features/patient/BodyPatient/Nurse/screens/patient_bookings_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class PatientBookingsScreen extends StatefulWidget {
  const PatientBookingsScreen({super.key});

  @override
  State<PatientBookingsScreen> createState() => _PatientBookingsScreenState();
}

class _PatientBookingsScreenState extends State<PatientBookingsScreen>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _bookings = [];
  bool _isLoading = true;
  String? _error;

  String _selectedFilter = 'الكل';
  final List<String> _filters = ['الكل', 'Pending', 'Confirmed', 'Completed'];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ✅ GET /api/Patient/Get-patient-bookings-Nurse
  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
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
        // ✅ FIX: بدل route name استخدم popUntil
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filteredBookings {
    if (_selectedFilter == 'الكل') return _bookings;
    return _bookings
        .where((b) =>
            (b['status'] ?? '').toString().toLowerCase() ==
            _selectedFilter.toLowerCase())
        .toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppColors.warning;
      case 'confirmed':
        return AppColors.primary;
      case 'completed':
        return AppColors.success;
      default:
        return AppColors.textGrey;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'معلق';
      case 'confirmed':
        return 'مؤكد';
      case 'completed':
        return 'مكتمل';
      default:
        return status;
    }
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
          'حجوزاتي',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Bar
          if (!_isLoading && _error == null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((f) {
                    final isActive = _selectedFilter == f;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFilter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.primary : AppColors.bg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isActive
                                ? AppColors.primary
                                : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          f == 'Pending'
                              ? 'معلق'
                              : f == 'Confirmed'
                                  ? 'مؤكد'
                                  : f == 'Completed'
                                      ? 'مكتمل'
                                      : f,
                          style: GoogleFonts.cairo(
                            color: isActive ? Colors.white : AppColors.textGrey,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const LoadingWidget();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    final filtered = _filteredBookings;

    if (filtered.isEmpty) {
      return EmptyState(
        message: _selectedFilter == 'الكل'
            ? 'لا توجد حجوزات بعد\nاحجز ممرضاً من قسم البحث'
            : 'لا توجد حجوزات بحالة "${_statusLabel(_selectedFilter)}"',
        icon: Icons.medical_services_rounded,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: filtered.length,
        itemBuilder: (ctx, i) {
          final b = filtered[i] as Map<String, dynamic>;
          final id = b['id'] ?? b['bookingID'] ?? '';
          final status = b['status'] ?? 'Pending';
          final shortId =
              id.toString().length > 8 ? id.toString().substring(0, 8) : id;

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _statusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          status.toLowerCase() == 'completed'
                              ? Icons.task_alt_rounded
                              : status.toLowerCase() == 'confirmed'
                                  ? Icons.check_circle_rounded
                                  : Icons.pending_actions_rounded,
                          color: _statusColor(status),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حجز #$shortId',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              _formatDate(b['requestDate'] ?? ''),
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: _statusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel(status),
                          style: GoogleFonts.cairo(
                            color: _statusColor(status),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.divider),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.location_on_rounded,
                    text:
                        '${b['address'] ?? ''}${(b['address'] ?? '').toString().isNotEmpty && (b['city'] ?? '').toString().isNotEmpty ? ', ' : ''}${b['city'] ?? ''}${(b['city'] ?? '').toString().isNotEmpty && (b['governorate'] ?? '').toString().isNotEmpty ? ', ' : ''}${b['governorate'] ?? ''}',
                  ),
                  if ((b['nurseId'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _DetailRow(
                      icon: Icons.person_rounded,
                      text: 'ID الممرض: ${_shortText(b['nurseId'] ?? '')}',
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }

  String _shortText(String text) {
    if (text.length <= 12) return text;
    return '${text.substring(0, 12)}...';
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textGrey),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.textGrey,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}