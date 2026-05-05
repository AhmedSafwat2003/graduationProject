// lib/features/admin/doctors/pending_doctors_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';
import 'doctor_details_page.dart';

class PendingDoctorsPage extends StatefulWidget {
  const PendingDoctorsPage({super.key});

  @override
  State<PendingDoctorsPage> createState() => _PendingDoctorsPageState();
}

class _PendingDoctorsPageState extends State<PendingDoctorsPage> {
  List<DoctorSummary> _doctors = [];
  bool _isLoading = true;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getPendingDoctors(page: _page);
    if (mounted) setState(() { _doctors = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'طلبات الأطباء المعلقة'),
      body: _isLoading
          ? const LoadingWidget()
          : _doctors.isEmpty
              ? const EmptyState('لا يوجد أطباء معلقون')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _doctors.length,
                    itemBuilder: (_, i) => _DoctorCard(
                      doctor: _doctors[i],
                      isPending: true,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorDetailsPage(
                              doctorId: _doctors[i].id,
                              isPending: true,
                            ),
                          ),
                        );
                        _load();
                      },
                    ),
                  ),
                ),
    );
  }
}

// ─────────────────────────────────────────────

// lib/features/admin/doctors/confirmed_doctors_page.dart  (same file for simplicity)

class ConfirmedDoctorsPage extends StatefulWidget {
  const ConfirmedDoctorsPage({super.key});

  @override
  State<ConfirmedDoctorsPage> createState() => _ConfirmedDoctorsPageState();
}

class _ConfirmedDoctorsPageState extends State<ConfirmedDoctorsPage> {
  List<DoctorSummary> _doctors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getConfirmedDoctors();
    if (mounted) setState(() { _doctors = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'الأطباء المقبولون'),
      body: _isLoading
          ? const LoadingWidget()
          : _doctors.isEmpty
              ? const EmptyState('لا يوجد أطباء مقبولون')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _doctors.length,
                    itemBuilder: (_, i) => _DoctorCard(
                      doctor: _doctors[i],
                      isPending: false,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DoctorDetailsPage(
                            doctorId: _doctors[i].id,
                            isPending: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}

// ─── Shared card widget ───

class _DoctorCard extends StatelessWidget {
  final DoctorSummary doctor;
  final bool isPending;
  final VoidCallback onTap;

  const _DoctorCard({
    required this.doctor,
    required this.isPending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: kPrimary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_rounded,
                  color: kPrimary, size: 26),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullName,
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: kTextDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    doctor.email,
                    style: GoogleFonts.cairo(
                        fontSize: 12, color: kTextLight),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: kPrimary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          doctor.specialization,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: kPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${doctor.age} سنة',
                        style: GoogleFonts.cairo(
                            fontSize: 11, color: kTextLight),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Arrow
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isPending
                    ? kPending.withOpacity(0.1)
                    : kAccept.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isPending ? kPending : kAccept,
              ),
            ),
          ],
        ),
      ),
    );
  }
}