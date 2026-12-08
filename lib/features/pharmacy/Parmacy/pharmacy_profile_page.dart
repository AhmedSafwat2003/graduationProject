import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/auth_api_service.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/update_profile_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/change_password_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الملف الشخصي للصيدلية — تستخدم الـ Endpoints التالية:
///   GET  /api/Pharmacy/profile
///   GET  /api/Authentication/GetAllComments?TargetId=
///   PUT  /api/Authentication/UpdateProfile
///   PUT  /api/Authentication/ChangePasssword
///   POST /api/Authentication/LogOut
class PharmacyProfilePage extends StatefulWidget {
  const PharmacyProfilePage({Key? key}) : super(key: key);

  @override
  State<PharmacyProfilePage> createState() => _PharmacyProfilePageState();
}

class _PharmacyProfilePageState extends State<PharmacyProfilePage> {
  late Future<PharmacyProfile> _profileFuture;
  List<UserComment> _comments       = [];
  bool              _commentsLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── تحميل البيانات ───────────────────────────────────────────
  void _load() {
    setState(() {
      _profileFuture = PharmacyApiService.getProfile();
      _comments       = [];
    });

    _profileFuture.then((profile) async {
      if (!mounted) return;
      setState(() => _commentsLoading = true);
      try {
        final comments = await AuthApiService.getComments(profile.id);
        if (mounted) setState(() => _comments = comments);
      } catch (_) {
        // التعليقات اختيارية
      } finally {
        if (mounted) setState(() => _commentsLoading = false);
      }
    }).catchError((_) {});
  }

  // ── تسجيل الخروج ─────────────────────────────────────────────
  Future<void> _logOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.red, size: 22),
            SizedBox(width: 8),
            Text('تسجيل الخروج',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'هل أنت متأكد من تسجيل الخروج من حسابك؟',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:
                const Text('إلغاء', style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // إظهار loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );

    try {
      final prefs        = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refreshToken') ?? '';

      final success = await AuthApiService.logOut(refreshToken);

      if (!mounted) return;
      Navigator.pop(context); // إغلاق loading

      if (success) {
        await prefs.clear();
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
      } else {
        _showSnack('فشل تسجيل الخروج، حاول مرة أخرى', Colors.red);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // إغلاق loading
        _showSnack('خطأ في الاتصال: $e', Colors.red);
      }
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('الملف الشخصي',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon:     const Icon(Icons.refresh_rounded),
            tooltip:  'تحديث',
            onPressed: _load,
          ),
        ],
      ),
      body: FutureBuilder<PharmacyProfile>(
        future: _profileFuture,
        builder: (context, snap) {
          // ── حالة التحميل ──
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF1A73E8)),
                  SizedBox(height: 16),
                  Text('جاري تحميل البيانات...',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          // ── حالة الخطأ ──
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Colors.red, size: 56),
                    const SizedBox(height: 14),
                    Text(
                      '${snap.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon:  const Icon(Icons.refresh),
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

          final profile = snap.data!;
          return _buildContent(profile);
        },
      ),
    );
  }

  // ── محتوى الصفحة ─────────────────────────────────────────────
  Widget _buildContent(PharmacyProfile profile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ── Header ──────────────────────────────────────────
          _ProfileHeader(profile: profile),
          const SizedBox(height: 20),

          // ── قسم بيانات الحساب ────────────────────────────────
          _SectionTitle(title: 'بيانات الصيدلية', icon: Icons.store_outlined),
          const SizedBox(height: 10),

          _InfoCard(
            icon:  Icons.location_on_outlined,
            label: 'العنوان',
            value: '${profile.governorate} — ${profile.city}\n${profile.address}',
          ),
          _InfoCard(
            icon:  Icons.badge_outlined,
            label: 'رقم الترخيص',
            value: profile.pharmacyLicense,
          ),
          _InfoCard(
            icon:  Icons.phone_outlined,
            label: 'رقم الهاتف',
            value: profile.phone,
          ),
          _InfoCard(
            icon:  Icons.star_outline_rounded,
            label: 'التقييم',
            value: '${profile.rattingAverage.toStringAsFixed(1)} / 5.0',
            valueColor: const Color(0xFFF9A825),
          ),

          const SizedBox(height: 20),

          // ── التعليقات ─────────────────────────────────────────
          if (_commentsLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_comments.isNotEmpty) ...[
            _SectionTitle(
                title: 'تعليقات المرضى (${_comments.length})',
                icon:  Icons.comment_outlined),
            const SizedBox(height: 10),
            ..._comments.map((c) => _CommentCard(comment: c)),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.comment_outlined, color: Colors.grey, size: 20),
                  SizedBox(width: 8),
                  Text('لا توجد تعليقات بعد',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // ── قسم إجراءات الحساب ───────────────────────────────
          _SectionTitle(title: 'إعدادات الحساب', icon: Icons.settings_outlined),
          const SizedBox(height: 10),

          // زر تعديل الملف الشخصي
          _ActionButton(
            icon:  Icons.edit_outlined,
            label: 'تعديل الملف الشخصي',
            color: const Color(0xFF1A73E8),
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => UpdateProfilePage(
                    initialUserName:   profile.name,
                    initialGovernorate: profile.governorate,
                    initialAddress:    profile.address,
                    initialCity:       profile.city,
                  ),
                ),
              );
              if (updated == true) _load();
            },
          ),
          const SizedBox(height: 10),

          // زر تغيير كلمة المرور
          _ActionButton(
            icon:  Icons.lock_outline_rounded,
            label: 'تغيير كلمة المرور',
            color: const Color(0xFF9C27B0),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
            ),
          ),
          const SizedBox(height: 10),

          // فاصل قبل تسجيل الخروج
          const Divider(height: 24, thickness: 1),

          // زر تسجيل الخروج
          _ActionButton(
            icon:      Icons.logout_rounded,
            label:     'تسجيل الخروج',
            color:     Colors.red,
            filled:    true,
            onTap:     _logOut,
          ),

          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Sub-widgets
// ─────────────────────────────────────────────────────────────

// ── Header ────────────────────────────────────────────────────
class _ProfileHeader extends StatelessWidget {
  final PharmacyProfile profile;
  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
            begin: Alignment.topLeft,
            end:   Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF1A73E8).withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          // صورة الملف
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white24,
                backgroundImage:
                    (profile.realImg != null && profile.realImg!.isNotEmpty)
                        ? NetworkImage(profile.realImg!) as ImageProvider
                        : null,
                child: (profile.realImg == null || profile.realImg!.isEmpty)
                    ? const Icon(Icons.local_pharmacy,
                        color: Colors.white, size: 44)
                    : null,
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color:  Colors.white,
                  shape:  BoxShape.circle,
                  border: Border.all(color: const Color(0xFF1A73E8), width: 2),
                ),
                child: const Icon(Icons.verified,
                    color: Color(0xFF1A73E8), size: 16),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // الاسم
          Text(
            profile.name,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 4),

          // الهاتف
          Text(
            profile.phone,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),

          const SizedBox(height: 12),

          // تقييم ومحافظة
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HeaderBadge(
                icon:  Icons.star_rounded,
                label: '${profile.rattingAverage.toStringAsFixed(1)} / 5',
                color: const Color(0xFFFFC107),
              ),
              const SizedBox(width: 16),
              _HeaderBadge(
                icon:  Icons.location_on_rounded,
                label: profile.governorate,
                color: Colors.white70,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  const _HeaderBadge(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(color: color, fontSize: 13)),
      ],
    );
  }
}

// ── Section Title ──────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String   title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1A73E8), size: 18),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E))),
      ],
    );
  }
}

// ── Info Card ──────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   value;
  final Color?   valueColor;
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:  Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color:  Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
                color: Color(0xFFE8F0FE), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF1A73E8), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        const TextStyle(color: Colors.grey, fontSize: 11)),
                const SizedBox(height: 3),
                Text(value,
                    style: TextStyle(
                        fontSize:   14,
                        color: valueColor ?? const Color(0xFF1A1A2E),
                        fontWeight: valueColor != null
                            ? FontWeight.bold
                            : FontWeight.normal)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Comment Card ───────────────────────────────────────────────
class _CommentCard extends StatelessWidget {
  final UserComment comment;
  const _CommentCard({required this.comment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:  Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8F0FE)),
        boxShadow: [
          BoxShadow(
              color:  Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius:          15,
                backgroundColor: Color(0xFFE8F0FE),
                child: Icon(Icons.person, size: 16, color: Color(0xFF1A73E8)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  comment.patientName ?? 'مريض',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Text(
                _formatDate(comment.createdAt),
                style:
                    const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment.comment,
            style: const TextStyle(fontSize: 13, color: Color(0xFF444444)),
          ),
        ],
      ),
    );
  }

  String _formatDate(String raw) {
    try {
      final d = DateTime.parse(raw);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return raw;
    }
  }
}

// ── Action Button ──────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  final bool         filled;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  double.infinity,
      height: 52,
      child: filled
          ? ElevatedButton.icon(
              icon:  Icon(icon, size: 20),
              label: Text(label,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 1,
              ),
              onPressed: onTap,
            )
          : OutlinedButton.icon(
              icon:  Icon(icon, color: color, size: 20),
              label: Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: color.withOpacity(0.7)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onTap,
            ),
    );
  }
}