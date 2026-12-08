// lib/features/super_admin/dashboard/super_admin_home_page.dart
// ─── Main Page: Scaffold + Drawer ────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_core.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_dashboard_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_doctors_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_nurses_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_patients_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_pharmacies_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_settings_tab.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_widgets.dart';
import 'package:graduation_project/features/superAdmin/Users/super_admin_banned_page.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_api_service.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_login_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// NAV ITEM MODEL
// ─────────────────────────────────────────────────────────────────────────────
class NavItem {
  final IconData icon;
  final String   label;
  const NavItem({required this.icon, required this.label});
}

// ─────────────────────────────────────────────────────────────────────────────
// MAIN PAGE
// ─────────────────────────────────────────────────────────────────────────────
class SuperAdminHomePage extends StatefulWidget {
  const SuperAdminHomePage({super.key});

  @override
  State<SuperAdminHomePage> createState() => _SuperAdminHomePageState();
}

class _SuperAdminHomePageState extends State<SuperAdminHomePage>
    with TickerProviderStateMixin {
  int  _selectedIndex = 0;
  bool _apiInit       = false;

  late final AnimationController _fadeCtrl;
  late final Animation<double>   _fadeAnim;

  final _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<NavItem> _navItems = const [
    NavItem(icon: Icons.dashboard_rounded,        label: 'الرئيسية'),
    NavItem(icon: Icons.medical_services_rounded,  label: 'الأطباء'),
    NavItem(icon: Icons.health_and_safety_rounded, label: 'الممرضون'),
    NavItem(icon: Icons.local_pharmacy_rounded,    label: 'الصيدليات'),
    NavItem(icon: Icons.people_alt_rounded,        label: 'المرضى'),
    NavItem(icon: Icons.settings_rounded,          label: 'الإعدادات'),
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _initApi();
  }

  Future<void> _initApi() async {
    await SuperAdminApi.init();
    if (mounted) {
      setState(() => _apiInit = true);
      _fadeCtrl.forward();
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    setState(() => _selectedIndex = i);
    _fadeCtrl
      ..reset()
      ..forward();
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _openBannedPage() {
    _scaffoldKey.currentState?.closeDrawer();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BannedUsersPage()),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmDialog(
        title:        'تسجيل الخروج',
        message:      'هل تريد تسجيل الخروج من لوحة التحكم؟',
        confirmLabel: 'خروج',
        confirmColor: kRed,
      ),
    );
    if (confirm == true && mounted) {
      await SuperAdminApiService.logout();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const SuperAdminLoginPage()),
        (r) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_apiInit) {
      return const Scaffold(
        backgroundColor: kBg,
        body: Center(child: CircularProgressIndicator(color: kPurple)),
      );
    }

    final pages = [
      const DashboardTab(),
      const DoctorsTab(),
      const NursesTab(),
      const PharmaciesTab(),
      const PatientsTab(),
      const SettingsTab(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key:             _scaffoldKey,
        backgroundColor: kBg,

        drawer: Drawer(
          width: 240,
          child: _DrawerContent(
            selectedIndex: _selectedIndex,
            items:         _navItems,
            onTap:         _selectTab,
            onLogout:      _logout,
            onBannedTap:   _openBannedPage,
          ),
        ),

        appBar: AppBar(
          backgroundColor:        const Color(0xFF1E1040),
          elevation:              0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon:      const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: Row(
            children: [
              Container(
                padding:    const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color:        kPurple.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.shield_rounded,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Text(
                _navItems[_selectedIndex].label,
                style: GoogleFonts.cairo(
                    color:      Colors.white,
                    fontSize:   16,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          actions: [
            // ── زرار المحظورين في الـ AppBar ──
            IconButton(
              icon:    const Icon(Icons.block_rounded, color: kRed),
              onPressed: _openBannedPage,
              tooltip: 'المحظورون',
            ),
            IconButton(
              icon:      const Icon(Icons.logout_rounded, color: Colors.white54),
              onPressed: _logout,
              tooltip:   'تسجيل الخروج',
            ),
            const SizedBox(width: 4),
          ],
        ),

        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child:   pages[_selectedIndex],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRAWER CONTENT
// ─────────────────────────────────────────────────────────────────────────────
class _DrawerContent extends StatelessWidget {
  final int               selectedIndex;
  final List<NavItem>     items;
  final ValueChanged<int> onTap;
  final VoidCallback      onLogout;
  final VoidCallback      onBannedTap;

  const _DrawerContent({
    required this.selectedIndex,
    required this.items,
    required this.onTap,
    required this.onLogout,
    required this.onBannedTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1E1040),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            Container(
              padding:    const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color:        kPurple.withOpacity(0.25),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.shield_rounded,
                  color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),
            Text('Super Admin',
                style: GoogleFonts.cairo(
                    color:      Colors.white,
                    fontSize:   16,
                    fontWeight: FontWeight.w700)),
            Text('Medix Platform',
                style: GoogleFonts.cairo(
                    color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 24),
            const Divider(color: Colors.white12, indent: 16, endIndent: 16),
            const SizedBox(height: 8),

            // ── Nav items العادية ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ...List.generate(
                    items.length,
                    (i) => _DrawerItem(
                      item:     items[i],
                      selected: selectedIndex == i,
                      onTap:    () => onTap(i),
                    ),
                  ),

                  const SizedBox(height: 8),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 4),

                  // ── زرار المحظورين ──
                  _DrawerItem(
                    item: const NavItem(
                      icon:  Icons.block_rounded,
                      label: 'المحظورون',
                    ),
                    selected:  false,
                    onTap:     onBannedTap,
                    isBanned:  true,
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white12, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _DrawerItem(
                item: const NavItem(
                    icon: Icons.logout_rounded, label: 'تسجيل الخروج'),
                selected: false,
                onTap:    onLogout,
                isLogout: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRAWER ITEM
// ─────────────────────────────────────────────────────────────────────────────
class _DrawerItem extends StatelessWidget {
  final NavItem      item;
  final bool         selected;
  final VoidCallback onTap;
  final bool         isLogout;
  final bool         isBanned;

  const _DrawerItem({
    required this.item,
    required this.selected,
    required this.onTap,
    this.isLogout = false,
    this.isBanned = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color iconColor;
    final Color textColor;

    if (isLogout) {
      iconColor = kRed;
      textColor = kRed;
    } else if (isBanned) {
      iconColor = const Color(0xFFFF6B6B);
      textColor = const Color(0xFFFF6B6B);
    } else {
      iconColor = selected ? Colors.white : Colors.white60;
      textColor = selected ? Colors.white : Colors.white60;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin:   const EdgeInsets.symmetric(vertical: 3),
        padding:  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? kPurple
              : isBanned
                  ? kRed.withOpacity(0.12)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isBanned
              ? Border.all(color: kRed.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(item.icon, color: iconColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: GoogleFonts.cairo(
                    color:      textColor,
                    fontSize:   14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
            if (isBanned)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color:        kRed.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'إدارة',
                  style: GoogleFonts.cairo(
                    color:      const Color(0xFFFF6B6B),
                    fontSize:   10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}