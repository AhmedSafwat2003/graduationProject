// lib/features/admin/doctors/doctor_details_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';

class DoctorDetailsPage extends StatefulWidget {
  final String doctorId;
  final bool isPending;

  const DoctorDetailsPage({
    super.key,
    required this.doctorId,
    required this.isPending,
  });

  @override
  State<DoctorDetailsPage> createState() => _DoctorDetailsPageState();
}

class _DoctorDetailsPageState extends State<DoctorDetailsPage> {
  DoctorDetails? _doctor;
  bool _isLoading = true;
  bool _isActing  = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getDoctorDetails(widget.doctorId);
    if (mounted) setState(() { _doctor = data; _isLoading = false; });
  }

  Future<void> _changeStatus(String status) async {
    setState(() => _isActing = true);
    final result = await AdminDashboardService.changeStatus(
      userId: widget.doctorId,
      status: status,
    );
    if (!mounted) return;
    setState(() => _isActing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'], style: GoogleFonts.cairo()),
        backgroundColor: result['success'] ? kAccept : kReject,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (result['success']) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'تفاصيل الطبيب'),
      body: _isLoading
          ? const LoadingWidget()
          : _doctor == null
              ? const EmptyState('لم يتم العثور على البيانات')
              : Column(
                  children: [
                    // Scrollable content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Profile header ──
                            _ProfileHeader(
                              imgUrl:    _doctor!.img,
                              fullName:  _doctor!.fullName,
                              subtitle:  _doctor!.specialization,
                              badgeText: 'طبيب',
                              badgeColor: kPrimary,
                            ),

                            const SizedBox(height: 20),

                            // ── Personal Info ──
                            _InfoCard(
                              title: 'البيانات الشخصية',
                              icon:  Icons.person_outline_rounded,
                              children: [
                                InfoRow(icon: Icons.badge_outlined,         label: 'الرقم القومي',  value: _doctor!.ssn),
                                InfoRow(icon: Icons.alternate_email_rounded, label: 'اليوزرنيم',    value: _doctor!.userName),
                                InfoRow(icon: Icons.email_outlined,          label: 'البريد',        value: _doctor!.email),
                                InfoRow(icon: Icons.phone_outlined,          label: 'الهاتف',        value: _doctor!.phone),
                                InfoRow(icon: Icons.cake_outlined,           label: 'تاريخ الميلاد', value: _doctor!.bd),
                                InfoRow(icon: Icons.numbers_rounded,         label: 'العمر',         value: '${_doctor!.age} سنة'),
                                InfoRow(icon: Icons.wc_rounded,              label: 'الجنس',         value: _doctor!.gender),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Location ──
                            _InfoCard(
                              title: 'العنوان',
                              icon:  Icons.location_on_outlined,
                              children: [
                                InfoRow(icon: Icons.map_outlined,            label: 'المحافظة',  value: _doctor!.governorate),
                                InfoRow(icon: Icons.location_city_rounded,   label: 'المدينة',   value: _doctor!.city),
                                InfoRow(icon: Icons.home_outlined,           label: 'العنوان',   value: _doctor!.address),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Professional ──
                            _InfoCard(
                              title: 'البيانات المهنية',
                              icon:  Icons.work_outline_rounded,
                              children: [
                                InfoRow(icon: Icons.local_hospital_outlined, label: 'التخصص',        value: _doctor!.specialization),
                                InfoRow(icon: Icons.school_outlined,         label: 'الدرجة العلمية', value: _doctor!.degree),
                                InfoRow(icon: Icons.history_edu_outlined,    label: 'الخبرة',         value: '${_doctor!.experience} سنوات'),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Documents ──
                            const SectionHeader('الوثائق والصور'),
                            _PhotoGrid(doctor: _doctor!),

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),

                    // ── Action buttons ──
                    if (widget.isPending)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: _isActing
                            ? const Center(
                                child: CircularProgressIndicator(color: kPrimary))
                            : AcceptRejectButtons(
                                isLoading: _isActing,
                                onAccept: () => _changeStatus('Accepted'),
                                onReject: () => _changeStatus('Rejected'),
                              ),
                      ),
                  ],
                ),
    );
  }
}

// ─── Profile Header Widget ───
class _ProfileHeader extends StatelessWidget {
  final String? imgUrl;
  final String fullName;
  final String subtitle;
  final String badgeText;
  final Color badgeColor;

  const _ProfileHeader({
    this.imgUrl,
    required this.fullName,
    required this.subtitle,
    required this.badgeText,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: badgeColor.withOpacity(0.3), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: imgUrl != null
                ? Image.network(imgUrl!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _avatarPlaceholder(badgeColor))
                : _avatarPlaceholder(badgeColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: GoogleFonts.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kTextDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.cairo(
                      fontSize: 13, color: kTextLight),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: badgeColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarPlaceholder(Color color) => Container(
        color: color.withOpacity(0.1),
        child: Icon(Icons.person_rounded, color: color, size: 36),
      );
}

// ─── Info Card ───
class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: kPrimary),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: kTextDark,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          ...children,
        ],
      ),
    );
  }
}

// ─── Photo Grid ───
class _PhotoGrid extends StatelessWidget {
  final DoctorDetails doctor;
  const _PhotoGrid({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Profile image full width
        ImageCard(imageUrl: doctor.img, label: 'صورة شخصية', height: 200),
        const SizedBox(height: 12),
        // Crediate + Cert side by side
        Row(
          children: [
            Expanded(
              child: ImageCard(
                  imageUrl: doctor.crediateImg,
                  label: 'صورة البطاقة'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ImageCard(
                  imageUrl: doctor.certificationImg,
                  label: 'الشهادة'),
            ),
          ],
        ),
      ],
    );
  }
}