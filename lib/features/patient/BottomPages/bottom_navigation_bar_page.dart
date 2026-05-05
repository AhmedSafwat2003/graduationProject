import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BottomPages/appointments_page.dart';
import 'package:graduation_project/features/patient/BottomPages/chats_page.dart';
import 'package:graduation_project/features/patient/BottomPages/notification_page.dart';
import 'package:graduation_project/features/patient/patient_home.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/profile_page.dart';

class BottomNavigationBarPage extends StatefulWidget {
  const BottomNavigationBarPage({super.key});

  @override
  State<BottomNavigationBarPage> createState() =>
      _BottomNavigationBarPageState();
}

class _BottomNavigationBarPageState extends State<BottomNavigationBarPage> {
  int _currentIndex = 4;

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const ProfilePage(),
      const NotificationPage(),
      const AppointmentsPage(),
      const ChatsPage(),
      const PatientHome(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FD),
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        height: 72,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: const Color.fromARGB(252, 221, 227, 227)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              icon: Icons.account_circle,
              label: 'الحساب',
              index: 0,
            ),
            _buildNavItem(
              icon: Icons.notifications,
              label: 'الإشعارات',
              index: 1,
            ),
            _buildNavItem(
              icon: Icons.calendar_month,
              label: 'حجوزاتي',
              index: 2,
            ),
            _buildNavItem(icon: Icons.chat, label: 'المحادثات', index: 3),
            _buildNavItem(icon: Icons.home, label: 'الرئيسية', index: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    bool isSelected = _currentIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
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
                color: isSelected
                    ? const Color(0xFF0165FB)
                    : Colors.transparent,
                shape: BoxShape.circle,
                
              ),
              child: Icon(
                icon,
                color:
                 isSelected ? Colors.white   : Colors.grey,
                size: 25,
              ),
            ),


            const SizedBox(height: 1),


            Text(
              label,
              style:GoogleFonts.cairo(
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
