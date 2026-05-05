// lib/features/admin/pharmacies/pharmacy_details_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';

class PharmacyDetailsPage extends StatefulWidget {
  final String pharmacyId;
  final bool isPending;

  const PharmacyDetailsPage({
    super.key,
    required this.pharmacyId,
    required this.isPending,
  });

  @override
  State<PharmacyDetailsPage> createState() => _PharmacyDetailsPageState();
}

class _PharmacyDetailsPageState extends State<PharmacyDetailsPage> {
  PharmacyDetails? _pharmacy;
  bool _isLoading = true;
  bool _isActing  = false;

  static const Color _pharmColor = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data =
        await AdminDashboardService.getPharmacyDetails(widget.pharmacyId);
    if (mounted) setState(() { _pharmacy = data; _isLoading = false; });
  }

  Future<void> _changeStatus(String status) async {
    setState(() => _isActing = true);
    final result = await AdminDashboardService.changeStatus(
      userId: widget.pharmacyId,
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
      appBar: adminAppBar(title: 'تفاصيل الصيدلية'),
      body: _isLoading
          ? const LoadingWidget()
          : _pharmacy == null
              ? const EmptyState('لم يتم العثور على البيانات')
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Header ──
                            _PharmacyHeader(pharmacy: _pharmacy!),

                            const SizedBox(height: 20),

                            // ── Details ──
                            _InfoCard(
                              title: 'بيانات الصيدلية',
                              icon:  Icons.local_pharmacy_outlined,
                              color: _pharmColor,
                              children: [
                                InfoRow(icon: Icons.store_outlined,          label: 'الاسم',    value: _pharmacy!.name),
                                InfoRow(icon: Icons.phone_outlined,          label: 'الهاتف',   value: _pharmacy!.phone),
                                InfoRow(icon: Icons.wc_rounded,              label: 'الجنس',    value: _pharmacy!.gender),
                                InfoRow(icon: Icons.cake_outlined,           label: 'تاريخ الميلاد', value: _pharmacy!.bd),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Location ──
                            _InfoCard(
                              title: 'الموقع',
                              icon:  Icons.location_on_outlined,
                              color: _pharmColor,
                              children: [
                                InfoRow(icon: Icons.map_outlined,          label: 'المحافظة', value: _pharmacy!.governorate),
                                InfoRow(icon: Icons.location_city_rounded, label: 'المدينة',  value: _pharmacy!.city),
                                InfoRow(icon: Icons.home_outlined,         label: 'العنوان',  value: _pharmacy!.address),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Status ──
                            _InfoCard(
                              title: 'الحالة',
                              icon:  Icons.info_outline_rounded,
                              color: _pharmColor,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.circle,
                                          size: 10, color: kPrimary),
                                      const SizedBox(width: 10),
                                      Text('الحالة الحالية:   ',
                                          style: GoogleFonts.cairo(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: kTextDark,
                                          )),
                                      StatusBadge(_pharmacy!.status),
                                    ],
                                  ),
                                ),
                                InfoRow(
                                  icon:  Icons.description_outlined,
                                  label: 'رخصة الصيدلية',
                                  value: _pharmacy!.pharmacyLicense.isNotEmpty
                                      ? _pharmacy!.pharmacyLicense
                                      : '—',
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Images ──
                            const SectionHeader('صور الصيدلية'),
                            _PharmacyImages(pharmacy: _pharmacy!),

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),

                    // ── Action buttons ──
                    if (widget.isPending)
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                                    color: _pharmColor))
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

// ─── Pharmacy Header ───
class _PharmacyHeader extends StatelessWidget {
  final PharmacyDetails pharmacy;
  const _PharmacyHeader({required this.pharmacy});

  static const Color _color = Color(0xFF10B981);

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
          // Image
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _color.withOpacity(0.3), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: pharmacy.realImg != null
                ? Image.network(pharmacy.realImg!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder())
                : _placeholder(),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pharmacy.name,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: kTextDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${pharmacy.governorate} — ${pharmacy.city}',
                  style: GoogleFonts.cairo(
                      fontSize: 13, color: kTextLight),
                ),
                const SizedBox(height: 8),
                StatusBadge(pharmacy.status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
        color: _color.withOpacity(0.1),
        child: const Icon(Icons.local_pharmacy_rounded,
            color: _color, size: 36),
      );
}

// ─── Pharmacy Images ───
class _PharmacyImages extends StatelessWidget {
  final PharmacyDetails pharmacy;
  const _PharmacyImages({required this.pharmacy});

  @override
  Widget build(BuildContext context) {
    return ImageCard(
      imageUrl: pharmacy.realImg,
      label: 'صورة الصيدلية',
      height: 220,
    );
  }
}

// ─── Reusable info card ───
class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.color,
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
              Icon(icon, size: 18, color: color),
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