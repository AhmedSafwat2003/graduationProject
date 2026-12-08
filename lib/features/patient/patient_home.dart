import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/iot/login_page.dart';
import 'package:graduation_project/features/iot/home_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/specializations_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/patient/patient_search_nurse_screen.dart';
import 'package:graduation_project/features/patient/BodyPatient/medical%20profile/medical_profile_home.dart';
import 'package:graduation_project/features/patient/BodyPatient/nearest_services_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/tedical_tests/medical_tests_home_page.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/pharmacy/patientParmacy/nearest_pharmacies_page.dart';
// ← import the new page you just created:
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// ─────────────────────────────────────────
//  Palette constants (keep consistent)
// ─────────────────────────────────────────
const _kBlue     = Color(0xFF0165FB);
const _kBlueDark = Color(0xFF0046B8);
const _kSurface  = Color(0xFFF4F8FF);

class PatientHome extends StatefulWidget {
  const PatientHome({super.key, required void Function() onNotifTap});

  @override
  State<PatientHome> createState() => _PatientHomeState();
}

class _PatientHomeState extends State<PatientHome> {
  String _firstName = '';
  String? _imgUrl;

  // IoT Data
  double _heartRate = 0;
  double _temperature = 0;
  double _oxygen = 0;
  bool _iotConnected = false;
  String _iotStatusMessage = '';
  Color _iotStatusColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _checkUserType();
    _loadProfile();
    _listenToIotData();
  }

  Future<void> _checkUserType() async {
    final userType = await LoginPatientApiService.getUserType();
    if (userType != 'Patient') {
      await LoginPatientApiService.logout();
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/patient-login');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى تسجيل الدخول كمريض'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadProfile() async {
    try {
      final result = await LoginPatientApiService.getProfile();
      if (!mounted) return;
      if (result['success'] == true) {
        final fullName = (result['fullName'] as String?)?.trim() ?? '';
        final imgPath = (result['img'] as String?)?.trim() ?? '';
        final nameParts = fullName
            .split(RegExp(r'[\s_]+'))
            .where((p) => p.trim().isNotEmpty)
            .toList();
        setState(() {
          _firstName = nameParts.isNotEmpty ? nameParts.first : '';
          _imgUrl = imgPath.isNotEmpty
              ? LoginPatientApiService.getFullImageUrl(imgPath)
              : null;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل البروفايل: $e');
    }
  }

  void _listenToIotData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    FirebaseDatabase.instance
        .ref('users/${user.uid}/realtime')
        .onValue
        .listen((event) {
      if (!mounted || event.snapshot.value == null) return;
      final data = Map<String, dynamic>.from(event.snapshot.value as Map);
      final hr   = (data['heartRate']   ?? 0).toDouble();
      final temp = (data['temperature'] ?? 0).toDouble();
      final ox   = (data['oxygen']      ?? 0).toDouble();
      setState(() {
        _heartRate = hr; _temperature = temp; _oxygen = ox;
        _iotConnected    = true;
        _iotStatusMessage = _buildStatusMessage(hr, temp, ox);
        _iotStatusColor   = _buildStatusColor(hr, temp, ox);
      });
    });
  }

  String _buildStatusMessage(double hr, double temp, double ox) {
    if (hr == 0 && temp == 0 && ox == 0) return 'في انتظار البيانات...';
    final w = <String>[];
    if (hr > 120) w.add('نبض مرتفع جداً ⚠️');
    if (hr < 50 && hr > 0) w.add('نبض منخفض جداً ⚠️');
    if (temp > 38) w.add('حرارة مرتفعة ⚠️');
    if (temp < 35 && temp > 0) w.add('حرارة منخفضة ⚠️');
    if (ox < 90 && ox > 0) w.add('أكسجين منخفض خطر 🚨');
    return w.isEmpty ? 'معدلاتك ممتازة! استمر ✅' : w.join(' | ');
  }

  Color _buildStatusColor(double hr, double temp, double ox) {
    if (ox < 90 && ox > 0) return Colors.red.shade300;
    if (hr > 120 || hr < 50 || temp > 38 || temp < 35) return Colors.orange.shade300;
    return Colors.white;
  }

  void _navigateToIot() {
    final user = FirebaseAuth.instance.currentUser;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => user != null ? HomePage() : LoginPage()));
  }

  // ── Navigate to nearest services ─────────
  void _navigateToNearest() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NearestServicesPage()),
    );
  }

  Widget _buildGreetingText() {
    return Row(
      textDirection: TextDirection.rtl,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(' مرحبا',
            style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
        if (_firstName.isNotEmpty)
          Flexible(
            child: Text(_firstName,
                style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }

  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kSurface,
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 8),

            // ── Header ──────────────────────
            _buildHeader(),

            const SizedBox(height: 14),

            // ── Nearest Banner ───────────────
            _buildNearestBanner(),

            const SizedBox(height: 14),

            // ── Service Grid Row 1 ───────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(child: _buildServiceCard(image: "images/D2.jpg", title: "ابحث عن دواء",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NearestPharmaciesPage())))),
                  const SizedBox(width: 10),
                  Expanded(child: _buildServiceCard(image: "images/doctor-with-his-arms-crossed-white-background.jpg", title: "ابحث عن طبيب",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpecializationsPage())))),
                  const SizedBox(width: 10),
                  Expanded(child: _buildServiceCard(image: "images/NURSEPHOTO.png", title: "ابحث عن ممرض",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientSearchNurseScreen())))),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Service Grid Row 2 ───────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(child: _buildServiceCard(image: "images/Tahalel.jpg", title: "الإشاعات والتحاليل",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalTestsHomePage())))),
                  const SizedBox(width: 10),
                  Expanded(child: _buildServiceCard(image: "images/follow helth.jpeg", title: "المراقبة الصحية",
                      onTap: _navigateToIot)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildServiceCard(image: "images/medical file2.png", title: "ملفي الطبي",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalProfilePage())))),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Health Stats Card (IoT) ──────
            _buildHealthCard(),

            const SizedBox(height: 16),

            // ── Offers Banner ────────────────
            _buildOffersBanner(),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  Header
  // ─────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.circle_notifications_outlined, size: 28, color: _kBlue),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const Spacer(),
          _buildGreetingText(),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.grey[200],
            backgroundImage: (_imgUrl != null && _imgUrl!.isNotEmpty)
                ? NetworkImage(_imgUrl!) as ImageProvider
                : const AssetImage("images/PicsArt_01-27-12.17.50.jpg"),
            onBackgroundImageError: (_imgUrl != null && _imgUrl!.isNotEmpty)
                ? (_, __) { if (mounted) setState(() => _imgUrl = null); }
                : null,
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  Nearest Banner  ← الجديدة
  // ─────────────────────────────────────────
  Widget _buildNearestBanner() {
    return GestureDetector(
      onTap: _navigateToNearest,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_kBlueDark, _kBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _kBlue.withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left arrow + button
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_ios_new, color: _kBlue, size: 14),
                      const SizedBox(width: 6),
                      Text('اعرف الأقرب',
                          style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _kBlue)),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            // Right text
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('أقرب خدمة ليك',
                    style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text('دكتور • صيدلية • معمل',
                    style: GoogleFonts.cairo(
                        fontSize: 12, color: Colors.white70)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _dotIndicator(true),
                    _dotIndicator(false),
                    _dotIndicator(false),
                    _dotIndicator(false),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.location_on_rounded,
                  color: Colors.white, size: 26),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dotIndicator(bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(right: 4),
      width: active ? 16 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.white38,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  Service Card (smaller)
  // ─────────────────────────────────────────
  Widget _buildServiceCard({
    required String image,
    required String title,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 130,                              // ← أصغر من 150
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.18), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundImage: AssetImage(image),
              backgroundColor: Colors.grey[200],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[850]),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  Health Stats Card (IoT)
  // ─────────────────────────────────────────
  Widget _buildHealthCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFF1E88E5).withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _iotBadge(),
              Text('ملخص صحتك اليوم',
                  style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(Icons.favorite, _heartRate > 0 ? '${_heartRate.toInt()}' : '--', 'نبض/د',
                  _heartRate > 120 || (_heartRate < 50 && _heartRate > 0) ? Colors.red.shade300 : const Color(0xFFEF5350)),
              _buildStatItem(Icons.thermostat, _temperature > 0 ? _temperature.toStringAsFixed(1) : '--', '°C',
                  _temperature > 38 || _temperature < 35 ? Colors.orange.shade300 : Colors.orangeAccent),
              _buildStatItem(Icons.air, _oxygen > 0 ? '${_oxygen.toInt()}' : '--', '% O₂',
                  _oxygen < 90 && _oxygen > 0 ? Colors.red.shade300 : const Color(0xFF81D4FA)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    _iotConnected ? _iotStatusMessage : 'اضغط المراقبة الصحية لتوصيل الساعة',
                    style: GoogleFonts.cairo(fontSize: 13, color: _iotConnected ? _iotStatusColor : Colors.white70, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  _iotConnected && _iotStatusMessage.contains('ممتازة') ? Icons.check_circle
                      : _iotConnected ? Icons.warning : Icons.watch_later_outlined,
                  color: Colors.white, size: 18,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iotBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iotConnected ? Icons.sensors : Icons.sensors_off,
              color: _iotConnected ? Colors.greenAccent : Colors.white54, size: 14),
          const SizedBox(width: 4),
          Text(_iotConnected ? 'متصل' : 'غير متصل',
              style: GoogleFonts.cairo(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 6),
        Text(value, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: GoogleFonts.cairo(fontSize: 11, color: Colors.white.withOpacity(0.85))),
      ],
    );
  }

  // ─────────────────────────────────────────
  //  Offers Banner
  // ─────────────────────────────────────────
  Widget _buildOffersBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF9FA8DA), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)]),
                child: Row(
                  children: List.generate(4, (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 7, height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == 0 ? _kBlue : Colors.grey[350],
                    ),
                  )),
                ),
              ),
              Text('عروض وفحوصات طبية',
                  style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Text('خد 15% خصم على التحاليل والأدوية',
              style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[700])),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('عرض التفاصيل',
                    style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              Icon(Icons.local_offer_rounded, size: 64, color: _kBlue.withOpacity(0.18)),
            ],
          ),
        ],
      ),
    );
  }
}