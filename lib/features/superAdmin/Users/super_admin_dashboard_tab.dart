// lib/features/super_admin/dashboard/super_admin_dashboard_tab.dart
// ─── Tab 0: Dashboard ────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  AppStats?      _stats;
  List<DoctorModel> _doctors    = [];
  List<Map>         _pendingDrs = [];
  bool              _loading    = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      SuperAdminApi.getStats(),
      SuperAdminApi.getAllDoctors(),
      SuperAdminApi.getPendingDoctors(),
    ]);
    if (mounted) {
      setState(() {
        _stats      = results[0] as AppStats?;
        _doctors    = results[1] as List<DoctorModel>;
        _pendingDrs = results[2] as List<Map>;
        _loading    = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AppLoader();
    return PageScroll(
      title:     'لوحة التحكم',
      subtitle:  'نظرة عامة على المنصة',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_stats != null) ...[
            const SectionTitle('إحصائيات المنصة'),
            const SizedBox(height: 12),
            _StatsGrid(stats: _stats!),
            const SizedBox(height: 24),
          ],
          if (_pendingDrs.isNotEmpty) ...[
            AlertBanner(
              icon:    Icons.pending_actions_rounded,
              color:   kAmber,
              message: 'يوجد ${_pendingDrs.length} طبيب ينتظر المراجعة',
            ),
            const SizedBox(height: 20),
          ],
          const SectionTitle('آخر الأطباء المسجلين'),
          const SizedBox(height: 10),
          ..._doctors.take(4).map((d) => PersonCard(
            id:         d.id,
            name:       d.fullName,
            email:      d.email,
            subtitle:   d.specialization,
            imageUrl:   d.img,
            badge:      null,
            badgeColor: kPurple,
            actions:    const [],
          )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STATS GRID
// ─────────────────────────────────────────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final AppStats stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      _SI('المرضى',    stats.patients,   Icons.people_alt_rounded,      kBlue,   kBlueLt),
      _SI('الأطباء',   stats.doctors,    Icons.medical_services_rounded, kPurple, kPurpleLt),
      _SI('الصيدليات', stats.pharmacies, Icons.local_pharmacy_rounded,   kAmber,  kAmberLt),
      _SI('الطلبات',   stats.orders,     Icons.shopping_bag_rounded,     kGreen,  kGreenLt),
    ];
    return GridView.count(
      crossAxisCount:   2,
      shrinkWrap:       true,
      physics:          const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing:  12,
      childAspectRatio: 1.9,
      children: items.map((s) => _StatCard(s)).toList(),
    );
  }
}

class _SI {
  final String name;
  final int    value;
  final IconData icon;
  final Color    color, bg;
  const _SI(this.name, this.value, this.icon, this.color, this.bg);
}

class _StatCard extends StatelessWidget {
  final _SI item;
  const _StatCard(this.item);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 10, offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding:    const EdgeInsets.all(9),
            decoration: BoxDecoration(
                color: item.bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment:  MainAxisAlignment.center,
              children: [
                Text('${item.value}',
                    style: GoogleFonts.cairo(
                        fontSize: 20, fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E1040))),
                Text(item.name,
                    style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}