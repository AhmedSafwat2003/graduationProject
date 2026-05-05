import 'package:flutter/material.dart';
import 'package:graduation_project/features/admin/AdminAuthentication/admin_login_page.dart';
import 'package:graduation_project/features/doctor/doctor_login_page.dart';
import 'package:graduation_project/features/doctor/doctor_register_page.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_login_page.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_register_page.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/patient_login_page.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/patient_register_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_login_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_register_page.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_login_page.dart';
import 'package:google_fonts/google_fonts.dart';

// ══════════════════════════════════════════════
// نموذج الـ Role
// ══════════════════════════════════════════════
class _Role {
  final String key;
  final String title;
  final IconData icon;
  final Color color;      // لون الكارد
  final bool loginOnly;   // true = تسجيل دخول فقط (Admin & SuperAdmin)

  const _Role({
    required this.key,
    required this.title,
    required this.icon,
    required this.color,
    this.loginOnly = false,
  });
}

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage>
    with SingleTickerProviderStateMixin {
  String? _selected;
  late AnimationController _btnAnim;
  late Animation<double> _btnSlide;

  // ══ الأدوار العادية (لوجن + تسجيل) ══
  static const _normalRoles = <_Role>[
    _Role(
      key: 'doctor',
      title: 'دكتور',
      icon: Icons.medical_information_outlined,
      color: Color(0xFF0165FB),
    ),
    _Role(
      key: 'nurse',
      title: 'ممرض',
      icon: Icons.local_hospital_outlined,
      color: Color(0xFF0165FB),
    ),
    _Role(
      key: 'patient',
      title: 'مريض',
      icon: Icons.person_outline,
      color: Color(0xFF0165FB),
    ),
    _Role(
      key: 'pharmacy',
      title: 'صيدلية',
      icon: Icons.local_pharmacy_outlined,
      color: Color(0xFF0165FB),
    ),
  ];

  // ══ أدوار الإدارة (لوجن فقط) ══
  static const _adminRoles = <_Role>[
    _Role(
      key: 'admin',
      title: 'أدمن',
      icon: Icons.admin_panel_settings_outlined,
      color: Color(0xFFD97706),
      loginOnly: true,
    ),
    _Role(
      key: 'super_admin',
      title: 'سوبر أدمن',
      icon: Icons.shield_outlined,
      color: Color(0xFFDC2626),
      loginOnly: true,
    ),
  ];

  _Role? get _selectedRole {
    try {
      return [..._normalRoles, ..._adminRoles]
          .firstWhere((r) => r.key == _selected);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _btnAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _btnSlide = CurvedAnimation(parent: _btnAnim, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _btnAnim.dispose();
    super.dispose();
  }

  void _select(String key) {
    setState(() => _selected = key);
    _btnAnim.forward(from: 0);
  }

  // ══ Navigation ══
  void _goLogin(String key) {
    final pages = {
      'doctor': const DoctorLoginPage(),
      'nurse': const NurseLoginPage(),
      'patient': const PatientLoginPage(),
      'pharmacy': const PharmacyLoginPage(),
      'admin': const AdminLoginPage(),
      'super_admin': const SuperAdminLoginPage(),
    };
    final page = pages[key];
    if (page != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  void _goRegister(String key) {
    final pages = {
      'doctor': const DoctorRegisterPage(),
      'nurse': const NurseRegisterPage(),
      'patient': const PatientRegisterPage(),
      'pharmacy': const PharmacyRegisterPage(),
    };
    final page = pages[key];
    if (page != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Stack(
        children: [
          // ══ Background ══
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('images/download.jpg'),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Color(0x33FFFFFF),
                  BlendMode.lighten,
                ),
              ),
            ),
          ),
          // ══ Blue top arc ══
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0165FB), Color(0xFF013FC0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
              ),
            ),
          ),

          // ══ Content ══
          SafeArea(
            child: Column(
              children: [
                // ── Logo + Title ──
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    children: [
                      // Logo
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                              'images/Red Simple Medical Health Logo.png'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Medix',
                        style: GoogleFonts.cairo(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'اختر نوع حسابك للبدء',
                        style: GoogleFonts.cairo(
                          fontSize: 17,
                          color: Colors.white.withOpacity(0.85),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Scrollable Cards ──
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // ── Normal Roles 2x2 Grid ──
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 1.0,
                          children: _normalRoles
                              .map((r) => _buildRoleCard(r))
                              .toList(),
                        ),

                        const SizedBox(height: 20),

                        // ── Admin Section Label ──
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 1,
                                color: Colors.grey.shade300,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'الإدارة',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 1,
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // ── Admin Roles 2x1 Grid ──
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 1.15,
                          children: _adminRoles
                              .map((r) => _buildRoleCard(r, isAdmin: true))
                              .toList(),
                        ),

                        const SizedBox(height: 120), // space for bottom sheet
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ══ Bottom Action Sheet ══
          if (_selected != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(_btnSlide),
                child: _buildBottomSheet(),
              ),
            ),
        ],
      ),
    );
  }

  // ══ Role Card ══
  Widget _buildRoleCard(_Role role, {bool isAdmin = false}) {
    final isSelected = _selected == role.key;

    return GestureDetector(
      onTap: () => _select(role.key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? role.color : Colors.white.withOpacity(0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? role.color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: role.color.withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Stack(
          children: [
            // ── loginOnly badge ──
            if (role.loginOnly)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withOpacity(0.25)
                        : role.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),

            // ── Main Content ──
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon Circle
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
  
                    ),
                    child: Icon(
                      role.icon,
                      size: 55,
                      color: isSelected ? Colors.white : role.color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    role.title,
                    style: GoogleFonts.cairo(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══ Bottom Action Sheet ══
  Widget _buildBottomSheet() {
    final role = _selectedRole;
    if (role == null) return const SizedBox();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Role indicator row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                role.loginOnly ? 'تسجيل دخول فقط' : 'اختر إجراءً',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: role.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(role.icon, size: 16, color: role.color),
                    const SizedBox(width: 6),
                    Text(
                      role.title,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: role.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Login Button (always shown) ──
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: () => _goLogin(role.key),
              icon: Icon(Icons.login_rounded,
                  color: Colors.white, size: 20),
              label: Text(
                'تسجيل الدخول',
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: role.color,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),

          // ── Register Button (only for non-admin) ──
          if (!role.loginOnly) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                onPressed: () => _goRegister(role.key),
                icon: Icon(Icons.person_add_outlined,
                    color: role.color, size: 20),
                label: Text(
                  'إنشاء حساب جديد',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: role.color,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: role.color, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],

          // ── Admin hint ──
          if (role.loginOnly) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline,
                    size: 15, color: Colors.grey.shade400),
                const SizedBox(width: 6),
                Text(
                  'يتم إنشاء حسابات الإدارة من قِبل النظام فقط',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}