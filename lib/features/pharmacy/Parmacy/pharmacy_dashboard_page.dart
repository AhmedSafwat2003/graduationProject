import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'pharmacy_profile_page.dart';
import 'sales_report_page.dart';
import 'update_location_page.dart';

/// لوحة التحكم — مرتبطة بـ:
///   GET /api/Pharmacy/profile
///   GET /api/Pharmacy/dashboard?pharmacyId=
class PharmacyDashboardPage extends StatefulWidget {
  final String pharmacyId;
  const PharmacyDashboardPage({Key? key, required this.pharmacyId, required void Function(int index) onNavigateToTab})
      : super(key: key);

  @override
  State<PharmacyDashboardPage> createState() => _PharmacyDashboardPageState();
}

class _PharmacyDashboardPageState extends State<PharmacyDashboardPage> {
  // ✅ نخزّن الـ profile في الـ state عشان نقدر نوصله من أي مكان
  PharmacyProfile? _profile;
  DashboardStats?  _stats;
  bool   _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error   = null;
    });
    try {
      final results = await Future.wait([
        PharmacyApiService.getProfile(),
        PharmacyApiService.getDashboard(widget.pharmacyId),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as PharmacyProfile;
        _stats   = results[1] as DashboardStats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = e.toString();
        _loading = false;
      });
    }
  }

  void _go(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('لوحة التحكم',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _buildBody(),
    );
  }

  Widget _buildBody() {
    final profile = _profile!;
    final stats   = _stats!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── بطاقة الصيدلية ──────────────────────────────
          _ProfileCard(
            profile: profile,
            onTap: () => _go(const PharmacyProfilePage()),
          ),
          const SizedBox(height: 24),

 

          // ── إجراءات سريعة ───────────────────────────────
          const _SectionTitle(title: 'إجراءات سريعة'),
          const SizedBox(height: 12),
          _QuickActionsGrid(
            onProfile: () => _go(const PharmacyProfilePage()),
            // ✅ profile.id متاح هنا لأننا في _buildBody
            onSales: () => _go(SalesReportPage(pharmacyId: profile.id)),
            onLocation: () => _go(UpdateLocationPage(
              currentLat: profile.latitude,
              currentLng: profile.longitude,
            )),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Sub-widgets
// ─────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E)),
      );
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 56),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A73E8),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
}

// ── بطاقة الصيدلية ──────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final PharmacyProfile profile;
  final VoidCallback onTap;
  const _ProfileCard({required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A73E8).withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white24,
              backgroundImage: (profile.realImg != null &&
                      profile.realImg!.isNotEmpty)
                  ? NetworkImage(profile.realImg!)
                  : null,
              child: (profile.realImg == null || profile.realImg!.isEmpty)
                  ? const Icon(Icons.local_pharmacy,
                      color: Colors.white, size: 32)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${profile.governorate} — ${profile.city}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    profile.phone,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}

// ── شبكة الإحصائيات ─────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final cards = [
    
    ];

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.05,
      children: cards.map((d) => _StatCard(data: d)).toList(),
    );
  }
}

class _StatData {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final Color bg;
  const _StatData({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.bg,
  });
}

class _StatCard extends StatelessWidget {
  final _StatData data;
  const _StatCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: data.color.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: data.bg, shape: BoxShape.circle),
            child: Icon(data.icon, color: data.color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(data.value,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: data.color)),
          const SizedBox(height: 3),
          Text(data.title,
              style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ── شريط التقييم ─────────────────────────────────────────────
class _RatingBar extends StatelessWidget {
  final num rating;
  const _RatingBar({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
                color: Color(0xFFFFFDE7), shape: BoxShape.circle),
            child: const Icon(Icons.star, color: Color(0xFFFFC107), size: 24),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('متوسط التقييم',
                  style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
              Row(
                children: [
                  Text(
                    rating.toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFFC107)),
                  ),
                  const Text(' / 5',
                      style: TextStyle(fontSize: 13, color: Colors.grey)),
                ],
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < rating.round() ? Icons.star : Icons.star_border,
                color: const Color(0xFFFFC107),
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── شبكة الإجراءات السريعة ───────────────────────────────────
class _QuickActionsGrid extends StatelessWidget {
  final VoidCallback onProfile;
  final VoidCallback onSales;
  final VoidCallback onLocation;
  const _QuickActionsGrid({
    required this.onProfile,
    required this.onSales,
    required this.onLocation,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      _ActionData(
        icon: Icons.person_outline,
        label: 'الملف الشخصي',
        color: const Color(0xFF1A73E8),
        bg: const Color(0xFFE8F0FE),
        onTap: onProfile,
      ),

      _ActionData(
        icon: Icons.location_on_outlined,
        label: 'تحديث الموقع',
        color: const Color(0xFFE53935),
        bg: const Color(0xFFFFEBEE),
        onTap: onLocation,
      ),
    ];

    return Column(
      children: actions
          .map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ActionTile(data: a),
              ))
          .toList(),
    );
  }
}

class _ActionData {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _ActionData({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });
}

class _ActionTile extends StatelessWidget {
  final _ActionData data;
  const _ActionTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: data.color.withOpacity(0.12),
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration:
                    BoxDecoration(color: data.bg, shape: BoxShape.circle),
                child: Icon(data.icon, color: data.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.label,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF222222)),
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: data.color, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}