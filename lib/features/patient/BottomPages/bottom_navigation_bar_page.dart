import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BottomPages/appointments_page.dart';
import 'package:graduation_project/features/patient/BottomPages/chats_page.dart';
import 'package:graduation_project/features/patient/BottomPages/notification_system.dart' hide PatientHome, ChatsPage;
import 'package:graduation_project/features/patient/patient_home.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/profile_page.dart';

// ✅ الملف الصح — إشعارات المريض مع AppBadgeProvider

class BottomNavigationBarPage extends StatefulWidget {
  const BottomNavigationBarPage({super.key});

  @override
  State<BottomNavigationBarPage> createState() =>
      _BottomNavigationBarPageState();
}

class _BottomNavigationBarPageState extends State<BottomNavigationBarPage> {
  int _currentIndex = 4;
  final _badge = AppBadgeProvider();

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const ProfilePage(),
      const NotificationPage(),    // ✅ صفحة الإشعارات الصح
      const AppointmentsPage(),
      const ChatsPage(),
      PatientHome(
        onNotifTap: () => _onTabTap(1), // ✅ جرس الـ Home يفتح تاب الإشعارات
      ),
    ];

    // ✅ تشغيل البادج والـ polling
    _badge.addListener(_rebuild);
    AppBadgeProvider.initLocalNotifications().then((_) {
      _badge.startPolling();
    });
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _badge.removeListener(_rebuild);
    super.dispose();
  }

  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    if (index == 1) {
      // ✅ لما يفتح الإشعارات امسح البادج وعمل refresh
      _badge.clearNotifBadge();
      _badge.refresh();
    }
    if (index == 3) {
      // ✅ لما يفتح الشات امسح بادج الشات
      _badge.clearChatBadge();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FD),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        height: 72,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color.fromARGB(252, 221, 227, 227)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(icon: Icons.account_circle, label: 'الحساب', index: 0),
            // ✅ تاب الإشعارات مع البادج
            _buildNavItemWithBadge(
              icon: Icons.notifications,
              label: 'الإشعارات',
              index: 1,
              badgeCount: _badge.notifUnread,
            ),
            _buildNavItem(icon: Icons.calendar_month, label: 'حجوزاتي', index: 2),
            // ✅ تاب الشات مع البادج
            _buildNavItemWithBadge(
              icon: Icons.chat,
              label: 'المحادثات',
              index: 3,
              badgeCount: _badge.chatUnread,
            ),
            _buildNavItem(icon: Icons.home, label: 'الرئيسية', index: 4),
          ],
        ),
      ),
    );
  }

  // ===== تاب عادي بدون بادج =====
  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0165FB) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey,
                size: 25,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: GoogleFonts.cairo(
                color: isSelected ? const Color(0xFF0165FB) : Colors.grey,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== تاب مع بادج للإشعارات والشات =====
  Widget _buildNavItemWithBadge({
    required IconData icon,
    required String label,
    required int index,
    required int badgeCount,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF0165FB)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? Colors.white : Colors.grey,
                    size: 25,
                  ),
                ),
                // ✅ البادج الأحمر
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (c, a) =>
                          ScaleTransition(scale: a, child: c),
                      child: Container(
                        key: ValueKey(badgeCount),
                        padding: EdgeInsets.symmetric(
                          horizontal: badgeCount > 9 ? 5 : 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          badgeCount > 99 ? '+99' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: GoogleFonts.cairo(
                color: isSelected ? const Color(0xFF0165FB) : Colors.grey,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}