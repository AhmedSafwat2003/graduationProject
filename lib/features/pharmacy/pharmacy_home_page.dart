import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dash_board_page.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dashboard_api_service.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_inventory_page.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_orders_page.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_profile_page.dart';

class PharmacyHomePage extends StatefulWidget {
  const PharmacyHomePage({super.key});

  @override
  State<PharmacyHomePage> createState() => _PharmacyHomePageState();
}

class _PharmacyHomePageState extends State<PharmacyHomePage> {
  int _currentIndex = 0;
  String _pharmacyId = '';
  bool _isLoadingId = true;

  @override
  void initState() {
    super.initState();
    _loadPharmacyId();
  }

  Future<void> _loadPharmacyId() async {
    final result = await PharmacyDashboardApiService.getMyProfile();
    if (!mounted) return;
    if (result['success']) {
      final id = result['data']?['id'] ?? '';
      setState(() {
        _pharmacyId = id.toString();
        _isLoadingId = false;
      });
    } else {
      setState(() => _isLoadingId = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingId) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F7FB),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF0165FB)),
        ),
      );
    }

    if (_pharmacyId.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 56),
              const SizedBox(height: 16),
              Text(
                'تعذّر تحميل بيانات الصيدلية',
                style: GoogleFonts.cairo(fontSize: 16, color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() => _isLoadingId = true);
                  _loadPharmacyId();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0165FB),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('إعادة المحاولة',
                    style: GoogleFonts.cairo(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    // ✅ 4 tabs: Dashboard | Inventory | Orders | Profile
    final pages = [
      PharmacyDashboardPage(pharmacyId: _pharmacyId),
      PharmacyInventoryPage(pharmacyId: _pharmacyId),
      const PharmacyOrdersPage(),
      PharmacyProfilePage(pharmacyId: _pharmacyId),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            backgroundColor: Colors.white,
            selectedItemColor: const Color(0xFF0165FB),
            unselectedItemColor: Colors.grey.shade400,
            selectedLabelStyle:
                GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11),
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.medication_outlined),
                activeIcon: Icon(Icons.medication),
                label: 'المخزون',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'الطلبات',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.store_outlined),
                activeIcon: Icon(Icons.store),
                label: 'الصيدلية',
              ),
            ],
          ),
        ),
      ),
    );
  }
}