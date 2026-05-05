// lib/features/admin/nurses/nurse_details_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';

class NurseDetailsPage extends StatefulWidget {
  final String nurseId;
  final bool isPending;

  const NurseDetailsPage({
    super.key,
    required this.nurseId,
    required this.isPending,
  });

  @override
  State<NurseDetailsPage> createState() => _NurseDetailsPageState();
}

class _NurseDetailsPageState extends State<NurseDetailsPage> {
  NurseDetails? _nurse;
  bool _isLoading = true;
  bool _isActing  = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getNurseDetails(widget.nurseId);
    if (mounted) setState(() { _nurse = data; _isLoading = false; });
  }

  Future<void> _changeStatus(String status) async {
    setState(() => _isActing = true);
    final result = await AdminDashboardService.changeStatus(
      userId: widget.nurseId,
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

  static const Color _nurseColor = Color(0xFF8B5CF6);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'تفاصيل الممرض'),
      body: _isLoading
          ? const LoadingWidget()
          : _nurse == null
              ? const EmptyState('لم يتم العثور على البيانات')
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Profile Header ──
                            _NurseProfileHeader(nurse: _nurse!),

                            const SizedBox(height: 20),

                            // ── Personal Info ──
                            _InfoCard(
                              title: 'البيانات الشخصية',
                              icon: Icons.person_outline_rounded,
                              children: [
                                InfoRow(icon: Icons.badge_outlined,          label: 'الرقم القومي',  value: _nurse!.ssn),
                                InfoRow(icon: Icons.alternate_email_rounded,  label: 'اليوزرنيم',    value: _nurse!.userName),
                                InfoRow(icon: Icons.email_outlined,           label: 'البريد',        value: _nurse!.email),
                                InfoRow(icon: Icons.phone_outlined,           label: 'الهاتف',        value: _nurse!.phone),
                                InfoRow(icon: Icons.cake_outlined,            label: 'تاريخ الميلاد', value: _nurse!.bd),
                                InfoRow(icon: Icons.numbers_rounded,          label: 'العمر',         value: '${_nurse!.age} سنة'),
                                InfoRow(icon: Icons.wc_rounded,               label: 'الجنس',         value: _nurse!.gender),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Location ──
                            _InfoCard(
                              title: 'العنوان',
                              icon: Icons.location_on_outlined,
                              children: [
                                InfoRow(icon: Icons.map_outlined,           label: 'المحافظة', value: _nurse!.governorate),
                                InfoRow(icon: Icons.location_city_rounded,  label: 'المدينة',  value: _nurse!.city),
                                InfoRow(icon: Icons.home_outlined,          label: 'العنوان',  value: _nurse!.address),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Professional ──
                            _InfoCard(
                              title: 'البيانات المهنية',
                              icon: Icons.work_outline_rounded,
                              children: [
                                InfoRow(icon: Icons.school_outlined,      label: 'الدرجة العلمية', value: _nurse!.degree),
                                InfoRow(icon: Icons.history_edu_outlined, label: 'الخبرة',         value: '${_nurse!.experience} سنوات'),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Documents ──
                            const SectionHeader('الوثائق والصور'),
                            _NursePhotoGrid(nurse: _nurse!),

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
                                child: CircularProgressIndicator(
                                    color: _nurseColor))
                            : AcceptRejectButtons(
                                isLoading: _isActing,
                                onAccept:  () => _changeStatus('Accepted'),
                                onReject:  () => _changeStatus('Rejected'),
                              ),
                      ),
                  ],
                ),
    );
  }
}

// ─── Nurse profile header ───
class _NurseProfileHeader extends StatelessWidget {
  final NurseDetails nurse;
  const _NurseProfileHeader({required this.nurse});

  static const Color _color = Color(0xFF8B5CF6);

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
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _color.withOpacity(0.3), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: nurse.img != null
                ? Image.network(nurse.img!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder())
                : _placeholder(),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nurse.fullName,
                  style: GoogleFonts.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kTextDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nurse.degree,
                  style: GoogleFonts.cairo(fontSize: 13, color: kTextLight),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'ممرض',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: _color,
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

  Widget _placeholder() => Container(
        color: _color.withOpacity(0.1),
        child: const Icon(Icons.health_and_safety_rounded,
            color: _color, size: 36),
      );
}

// ─── Nurse Photo Grid ───
class _NursePhotoGrid extends StatelessWidget {
  final NurseDetails nurse;
  const _NursePhotoGrid({required this.nurse});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ImageCard(imageUrl: nurse.img, label: 'صورة شخصية', height: 200),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ImageCard(
                  imageUrl: nurse.crediateImg, label: 'صورة البطاقة'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ImageCard(
                  imageUrl: nurse.certificationImg, label: 'الشهادة'),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Reusable info card ───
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
              Icon(icon, size: 18, color: const Color(0xFF8B5CF6)),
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