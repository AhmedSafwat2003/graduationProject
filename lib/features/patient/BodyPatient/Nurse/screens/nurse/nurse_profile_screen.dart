// lib/features/patient/BodyPatient/Nurse/screens/nurse_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class NurseProfileScreen extends StatefulWidget {
  const NurseProfileScreen({super.key});

  @override
  State<NurseProfileScreen> createState() => _NurseProfileScreenState();
}

class _NurseProfileScreenState extends State<NurseProfileScreen>
    with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ✅ GET /api/Nurse/profile
  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await BookingApiService.getNurseProfile();
      if (!mounted) return;
      setState(() { _profile = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error     = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    await BookingApiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: _isLoading
          ? const LoadingWidget()
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : _buildProfile(),
    );
  }

  Widget _buildProfile() {
final p = _profile ?? {};
    final fullName = p['fullName']?.toString() ?? '';
    final userName = p['userName']?.toString() ?? '';
    final email    = p['email']?.toString() ?? '';
    final phone    = p['phone']?.toString() ?? '';
    final gender   = p['gender']?.toString() ?? '';
    final age      = p['age']?.toString() ?? '';
    final degree   = p['degree']?.toString() ?? '';
    final experience = p['experence']?.toString() ?? '';
    final bio      = p['bio']?.toString() ?? '';
    final gov      = p['governorate']?.toString() ?? '';
    final city     = p['city']?.toString() ?? '';
    final address  = p['address']?.toString() ?? '';
    final rating   = (p['rattingAverage'] as num?)?.toDouble() ?? 0.0;
    final price    = (p['pricePerDay'] as num?)?.toDouble() ?? 0.0;
    final imgUrl   = p['img']?.toString() ?? '';
    final certImg  = p['certification']?.toString() ?? '';
    final credImg  = p['crediateImg']?.toString() ?? '';

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Header ─────────────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppColors.primary,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: _logout,
                tooltip: 'تسجيل الخروج',
              ),
            ],
            title: Text('حسابي',
                style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 20)),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeader(
                  fullName, userName, imgUrl, rating, gender),
            ),
          ),

          // ── Body ───────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── Bio ──────────────────────────────────
                if (bio.isNotEmpty) ...[
                  _SectionCard(
                    title: 'نبذة عني',
                    icon:  Icons.info_outline_rounded,
                    child: Text(bio,
                        style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textGrey,
                            height: 1.6)),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Stats ─────────────────────────────────
                Row(
                  children: [
                    if (rating > 0)
                      Expanded(child: _MiniStat(
                        icon:  Icons.star_rounded,
                        label: 'التقييم',
                        value: rating.toStringAsFixed(1),
                        color: AppColors.warning,
                      )),
                    if (rating > 0) const SizedBox(width: 12),
                    if (price > 0)
                      Expanded(child: _MiniStat(
                        icon:  Icons.payments_rounded,
                        label: 'السعر/يوم',
                        value: '${price.toStringAsFixed(0)} ج',
                        color: AppColors.success,
                      )),
                    if (price > 0) const SizedBox(width: 12),
                    if (age.isNotEmpty)
                      Expanded(child: _MiniStat(
                        icon:  Icons.cake_rounded,
                        label: 'العمر',
                        value: '$age سنة',
                        color: AppColors.primary,
                      )),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Personal Info ─────────────────────────
                _SectionCard(
                  title: 'المعلومات الشخصية',
                  icon:  Icons.person_rounded,
                  child: Column(
                    children: [
                      if (email.isNotEmpty)
                        _InfoRow(Icons.email_rounded, 'البريد الإلكتروني', email),
                      if (phone.isNotEmpty)
                        _InfoRow(Icons.phone_rounded, 'رقم الهاتف', phone),
                      if (gender.isNotEmpty)
                        _InfoRow(Icons.wc_rounded, 'الجنس',
                            gender.toLowerCase() == 'male' ? 'ذكر' : 'أنثى'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Professional Info ─────────────────────
                _SectionCard(
                  title: 'المعلومات المهنية',
                  icon:  Icons.work_rounded,
                  child: Column(
                    children: [
                      if (degree.isNotEmpty)
                        _InfoRow(Icons.school_rounded, 'الدرجة العلمية', degree),
                      if (experience.isNotEmpty)
                        _InfoRow(Icons.timeline_rounded, 'سنوات الخبرة', experience),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Location ──────────────────────────────
                _SectionCard(
                  title: 'العنوان',
                  icon:  Icons.location_on_rounded,
                  child: Column(
                    children: [
                      if (gov.isNotEmpty)
                        _InfoRow(Icons.map_rounded, 'المحافظة', gov),
                      if (city.isNotEmpty)
                        _InfoRow(Icons.location_city_rounded, 'المدينة', city),
                      if (address.isNotEmpty)
                        _InfoRow(Icons.home_rounded, 'العنوان', address),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Certificates ──────────────────────────
                if (certImg.isNotEmpty || credImg.isNotEmpty) ...[
                  _SectionCard(
                    title: 'المستندات',
                    icon:  Icons.verified_rounded,
                    child: Column(
                      children: [
                        if (certImg.isNotEmpty)
                          _ImageTile(
                              label: 'شهادة التأهيل', url: certImg),
                        if (credImg.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _ImageTile(
                              label: 'الترخيص المهني', url: credImg),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Logout Button ─────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                    label: Text('تسجيل الخروج',
                        style: GoogleFonts.cairo(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String name, String userName, String imgUrl,
      double rating, String gender) {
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
            top: -40, right: -40,
            child: Container(
              width: 180, height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: 24, left: 0, right: 0,
            child: Column(
              children: [
                // صورة البروفايل
                CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: imgUrl.isNotEmpty
                      ? NetworkImage(imgUrl)
                      : null,
                  child: imgUrl.isEmpty
                      ? Icon(
                          gender.toLowerCase() == 'female'
                              ? Icons.woman_rounded
                              : Icons.man_rounded,
                          color: Colors.white,
                          size: 44,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '@$userName',
                  style: GoogleFonts.cairo(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                if (rating > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded,
                            color: AppColors.warning, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          rating.toStringAsFixed(1),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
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
}

// ─────────────────────────────────────────────────────────
// Reusable sub-widgets
// ─────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: AppColors.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: color)),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 10, color: AppColors.textGrey)),
        ],
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  final String label;
  final String url;

  const _ImageTile({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textGrey,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            url,
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 160,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Icon(Icons.broken_image_rounded,
                    color: AppColors.textGrey, size: 40),
              ),
            ),
          ),
        ),
      ],
    );
  }
}