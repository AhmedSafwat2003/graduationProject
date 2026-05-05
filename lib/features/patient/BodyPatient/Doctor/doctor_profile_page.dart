// lib/features/patient/BodyPatient/Doctor/doctor_profile_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/booking_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

class DoctorProfilePage extends StatefulWidget {
  final String doctorId;

  const DoctorProfilePage({super.key, required this.doctorId});

  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage>
    with TickerProviderStateMixin {
  static const Color _primary   = Color(0xFF0165FB);
  static const Color _primaryDk = Color(0xFF0047C3);
  static const Color _bg        = Color(0xFFF0F4FF);

  DoctorDetailsModel? _doctor;
  bool    _loading = true;
  String? _error;

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _load();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final doc = await MedixApiService.getDoctorDetails(widget.doctorId);
      if (mounted) {
        setState(() {
          _doctor  = doc;
          _loading = false;
          _error   = doc == null ? 'تعذر تحميل بيانات الطبيب' : null;
        });
        if (doc != null) _animCtrl.forward();
      }
    } catch (e) {
      if (mounted) setState(() {
        _error   = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  // ── Gender label ─────────────────────────────────────────────
  String _genderLabel(String? g) {
    if (g == null) return '';
    switch (g.toLowerCase()) {
      case 'male':   return 'ذكر';
      case 'female': return 'أنثى';
      default:       return g;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: _primary))
        : _error != null
            ? _ErrView(msg: _error!, onRetry: _load)
            : FadeTransition(opacity: _fadeAnim, child: _buildContent()),
  );

  Widget _buildContent() {
    final doc = _doctor!;
    return CustomScrollView(
      slivers: [
        _buildAppBar(doc),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
          sliver: SliverList(delegate: SliverChildListDelegate([

            // ── Rating + Quick Stats ─────────────────────────
            _QuickStats(doctor: doc),
            const SizedBox(height: 20),

            // ── Bio ──────────────────────────────────────────
            if (doc.bio?.isNotEmpty == true) ...[
              _SectionCard(
                title: 'نبذة عن الطبيب',
                icon:  Icons.info_outline_rounded,
                child: Text(
                  doc.bio!,
                  style: GoogleFonts.cairo(
                      fontSize: 14, color: Colors.grey[700], height: 1.7),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Personal Info ────────────────────────────────
            _SectionCard(
              title: 'المعلومات الشخصية',
              icon:  Icons.person_outline_rounded,
              child: Column(children: [
                if (doc.specialization?.isNotEmpty == true)
                  _InfoRow(
                    icon:  Icons.medical_services_rounded,
                    label: 'التخصص',
                    value: doc.specialization!,
                    color: _primary,
                  ),
                if (doc.degree?.isNotEmpty == true)
                  _InfoRow(
                    icon:  Icons.school_rounded,
                    label: 'الدرجة العلمية',
                    value: doc.degree!,
                    color: Colors.purple.shade400,
                  ),
                if (doc.experence?.isNotEmpty == true)
                  _InfoRow(
                    icon:  Icons.work_history_rounded,
                    label: 'سنوات الخبرة',
                    value: '${doc.experence} سنة',
                    color: Colors.teal.shade500,
                  ),
                _InfoRow(
                  icon:  Icons.wc_rounded,
                  label: 'الجنس',
                  value: _genderLabel(doc.gender),
                  color: Colors.orange.shade400,
                ),
                if (doc.age > 0)
                  _InfoRow(
                    icon:  Icons.cake_rounded,
                    label: 'العمر',
                    value: '${doc.age} سنة',
                    color: Colors.pink.shade400,
                  ),
              ]),
            ),
            const SizedBox(height: 16),

            // ── Location ─────────────────────────────────────
            if (doc.city.isNotEmpty || doc.governorate.isNotEmpty ||
                doc.address.isNotEmpty)
              _SectionCard(
                title: 'الموقع والعيادة',
                icon:  Icons.location_on_rounded,
                child: Column(children: [
                  if (doc.governorate.isNotEmpty)
                    _InfoRow(
                      icon:  Icons.map_rounded,
                      label: 'المحافظة',
                      value: doc.governorate,
                      color: Colors.red.shade400,
                    ),
                  if (doc.city.isNotEmpty)
                    _InfoRow(
                      icon:  Icons.location_city_rounded,
                      label: 'المدينة',
                      value: doc.city,
                      color: Colors.red.shade400,
                    ),
                  if (doc.address.isNotEmpty)
                    _InfoRow(
                      icon:  Icons.home_rounded,
                      label: 'العنوان',
                      value: doc.address,
                      color: Colors.red.shade400,
                    ),
                ]),
              ),

            if (doc.city.isNotEmpty || doc.governorate.isNotEmpty)
              const SizedBox(height: 16),

            // ── Contact ──────────────────────────────────────
            if (doc.phone?.isNotEmpty == true ||
                doc.clincNumbers.isNotEmpty)
              _SectionCard(
                title: 'بيانات التواصل',
                icon:  Icons.phone_rounded,
                child: Column(children: [
                  if (doc.phone?.isNotEmpty == true)
                    _InfoRow(
                      icon:  Icons.phone_android_rounded,
                      label: 'الهاتف',
                      value: doc.phone!,
                      color: Colors.green.shade500,
                    ),
                  ...doc.clincNumbers.asMap().entries.map((e) => _InfoRow(
                    icon:  Icons.local_phone_rounded,
                    label: 'عيادة ${e.key + 1}',
                    value: e.value,
                    color: Colors.green.shade500,
                  )),
                ]),
              ),

            const SizedBox(height: 28),

            // ── Book Button ──────────────────────────────────
            _BookBtn(doctor: doc),
          ])),
        ),
      ],
    );
  }

  SliverAppBar _buildAppBar(DoctorDetailsModel doc) => SliverAppBar(
    expandedHeight: 300,
    pinned:          true,
    backgroundColor: _primary,
    elevation:       0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded,
          color: Colors.white),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text(
      'د. ${doc.fullName}',
      style: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white),
    ),
    centerTitle: true,
    flexibleSpace: FlexibleSpaceBar(
      background: _AppBarBackground(doctor: doc),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════
// APP BAR BACKGROUND
// ══════════════════════════════════════════════════════════════════
class _AppBarBackground extends StatelessWidget {
  final DoctorDetailsModel doctor;
  const _AppBarBackground({required this.doctor});

  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);
  static const Color _ac = Color(0xFF4D9FFF);

  @override
  Widget build(BuildContext ctx) => Stack(
    fit: StackFit.expand,
    children: [
      // Gradient BG
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end:   Alignment.bottomRight,
            colors: [_pd, _p, _ac],
          ),
        ),
      ),
      // Decorative circles
      Positioned(
        top: -50, right: -50,
        child: Container(
          width: 200, height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(.05),
          ),
        ),
      ),
      Positioned(
        bottom: -30, left: -30,
        child: Container(
          width: 150, height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(.04),
          ),
        ),
      ),
      // Doctor info
      Positioned(
        bottom: 30,
        left: 0, right: 0,
        child: Column(
          children: [
            // Avatar
            Container(
              width:  100,
              height: 100,
              decoration: BoxDecoration(
                shape:  BoxShape.circle,
                color:  Colors.white.withOpacity(.2),
                border: Border.all(color: Colors.white.withOpacity(.6), width: 3),
                boxShadow: [
                  BoxShadow(
                    color:      Colors.black.withOpacity(.2),
                    blurRadius: 20,
                    offset:     const Offset(0, 8),
                  ),
                ],
                image: doctor.img?.isNotEmpty == true
                    ? DecorationImage(
                        image: NetworkImage(doctor.img!),
                        fit:   BoxFit.cover,
                      )
                    : null,
              ),
              child: doctor.img?.isNotEmpty != true
                  ? const Icon(Icons.person_rounded,
                      size: 54, color: Colors.white70)
                  : null,
            ),
            const SizedBox(height: 12),
            // Name
            Text(
              'د. ${doctor.fullName}',
              style: GoogleFonts.cairo(
                  fontSize: 20, fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
            if (doctor.specialization?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color:        Colors.white.withOpacity(.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  doctor.specialization!,
                  style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: Colors.white.withOpacity(.9)),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

// ══════════════════════════════════════════════════════════════════
// QUICK STATS ROW
// ══════════════════════════════════════════════════════════════════
class _QuickStats extends StatelessWidget {
  final DoctorDetailsModel doctor;
  const _QuickStats({required this.doctor});

  @override
  Widget build(BuildContext ctx) => Row(
    children: [
      _StatChip(
        icon:  Icons.star_rounded,
        label: doctor.rattingAverage > 0
            ? doctor.rattingAverage.toStringAsFixed(1)
            : '—',
        sub:   'التقييم',
        color: Colors.amber,
      ),
      const SizedBox(width: 12),
      _StatChip(
        icon:  Icons.work_history_rounded,
        label: doctor.experence?.isNotEmpty == true
            ? '${doctor.experence} سنة'
            : '—',
        sub:   'الخبرة',
        color: Colors.teal,
      ),
      const SizedBox(width: 12),
      _StatChip(
        icon:  Icons.location_on_rounded,
        label: doctor.city.isNotEmpty ? doctor.city : '—',
        sub:   'المدينة',
        color: Colors.red,
      ),
    ],
  );
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String   label, sub;
  final Color    color;
  const _StatChip({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext ctx) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(.055),
            blurRadius: 14,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:        color.withOpacity(.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.cairo(
              fontSize: 13, fontWeight: FontWeight.bold,
              color: Colors.black87),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          sub,
          style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500]),
        ),
      ]),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════
// SECTION CARD
// ══════════════════════════════════════════════════════════════════
class _SectionCard extends StatelessWidget {
  final String   title;
  final IconData icon;
  final Widget   child;
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);

  @override
  Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color:      Colors.black.withOpacity(.055),
          blurRadius: 18,
          offset:     const Offset(0, 4),
        ),
      ],
    ),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Text(
          title,
          style: GoogleFonts.cairo(
              fontSize: 16, fontWeight: FontWeight.bold,
              color: Colors.black87),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_pd, _p]),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      ]),
      const SizedBox(height: 4),
      Divider(color: Colors.grey.shade100, thickness: 1.2),
      const SizedBox(height: 10),
      child,
    ]),
  );
}

// ══════════════════════════════════════════════════════════════════
// INFO ROW
// ══════════════════════════════════════════════════════════════════
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String   label, value;
  final Color    color;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.cairo(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: Colors.black87),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 10),
        Column(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color:        color.withOpacity(.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500]),
          ),
        ]),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════════
// BOOK BUTTON
// ══════════════════════════════════════════════════════════════════
class _BookBtn extends StatelessWidget {
  final DoctorDetailsModel doctor;
  const _BookBtn({required this.doctor});

  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);
  static const Color _ac = Color(0xFF4D9FFF);

  @override
  Widget build(BuildContext ctx) => SizedBox(
    width:  double.infinity,
    height: 58,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_pd, _p, _ac],
          begin:  Alignment.centerLeft,
          end:    Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      _p.withOpacity(.4),
            blurRadius: 18,
            offset:     const Offset(0, 7),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () {
          // تحويل DoctorDetailsModel → DoctorModel لصفحة الحجز
          final dm = DoctorModel(
            id:             doctor.id,
            fullName:       doctor.fullName,
            userName:       doctor.userName,
            email:          doctor.email,
            gender:         doctor.gender,
            img:            doctor.img,
            age:            doctor.age,
            governorate:    doctor.governorate,
            city:           doctor.city,
            address:        doctor.address,
            rattingAverage: doctor.rattingAverage,
            bio:            doctor.bio,
            phone:          doctor.phone ?? '',
            clincNumbers:   doctor.clincNumbers,
            experence:      doctor.experence,
            degree:         doctor.degree,
          );
          Navigator.push(
            ctx,
            MaterialPageRoute(
              builder: (_) => BookingPage(doctor: dm),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor:     Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          padding: EdgeInsets.zero,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_month_rounded,
                color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              'احجز موعداً الآن',
              style: GoogleFonts.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════
// ERROR VIEW
// ══════════════════════════════════════════════════════════════════
class _ErrView extends StatelessWidget {
  final String       msg;
  final VoidCallback onRetry;
  const _ErrView({required this.msg, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
        const SizedBox(height: 12),
        Text(
          msg,
          style:     GoogleFonts.cairo(fontSize: 14, color: Colors.grey.shade700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: onRetry,
          icon:  const Icon(Icons.refresh, color: Colors.white),
          label: Text('إعادة المحاولة',
              style: GoogleFonts.cairo(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0165FB),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ]),
    ),
  );
}