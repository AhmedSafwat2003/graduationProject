// lib/features/admin/pharmacies/pharmacies_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';
import 'pharmacy_details_page.dart';

class PharmaciesPage extends StatefulWidget {
  const PharmaciesPage({super.key});

  @override
  State<PharmaciesPage> createState() => _PharmaciesPageState();
}

class _PharmaciesPageState extends State<PharmaciesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<_TabItem> _tabs = const [
    _TabItem(label: 'المعلقة',   status: 'Pending',  color: kPending),
    _TabItem(label: 'المقبولة',  status: 'Accepted', color: kAccept),
    _TabItem(label: 'المرفوضة', status: 'Rejected', color: kReject),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: kTextDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'إدارة الصيدليات',
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kTextDark,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelStyle: GoogleFonts.cairo(
              fontSize: 14, fontWeight: FontWeight.w700),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 13),
          labelColor: kPrimary,
          unselectedLabelColor: kTextLight,
          indicatorColor: kPrimary,
          indicatorWeight: 3,
          tabs: _tabs
              .map((t) => Tab(text: t.label))
              .toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs
            .map((t) => _PharmacyTab(
                  status: t.status,
                  accentColor: t.color,
                ))
            .toList(),
      ),
    );
  }
}

class _TabItem {
  final String label;
  final String status;
  final Color color;
  const _TabItem({
    required this.label,
    required this.status,
    required this.color,
  });
}

// ─── Single tab content ───

class _PharmacyTab extends StatefulWidget {
  final String status;
  final Color accentColor;

  const _PharmacyTab({required this.status, required this.accentColor});

  @override
  State<_PharmacyTab> createState() => _PharmacyTabState();
}

class _PharmacyTabState extends State<_PharmacyTab>
    with AutomaticKeepAliveClientMixin {
  List<PharmacySummary> _pharmacies = [];
  bool _isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getPharmaciesByStatus(
      status: widget.status,
    );
    if (mounted) setState(() { _pharmacies = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _isLoading
        ? const LoadingWidget()
        : _pharmacies.isEmpty
            ? EmptyState('لا توجد صيدليات ${widget.status == 'Pending' ? 'معلقة' : widget.status == 'Accepted' ? 'مقبولة' : 'مرفوضة'}')
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pharmacies.length,
                  itemBuilder: (_, i) => _PharmacyCard(
                    pharmacy:    _pharmacies[i],
                    accentColor: widget.accentColor,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PharmacyDetailsPage(
                            pharmacyId: _pharmacies[i].id,
                            isPending:  widget.status == 'Pending',
                          ),
                        ),
                      );
                      if (widget.status == 'Pending') _load();
                    },
                  ),
                ),
              );
  }
}

// ─── Pharmacy card ───

class _PharmacyCard extends StatelessWidget {
  final PharmacySummary pharmacy;
  final Color accentColor;
  final VoidCallback onTap;

  const _PharmacyCard({
    required this.pharmacy,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Pharmacy image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft:     Radius.circular(14),
                bottomLeft:  Radius.circular(14),
              ),
              child: SizedBox(
                width: 90,
                height: 90,
                child: pharmacy.realImg != null
                    ? Image.network(
                        pharmacy.realImg!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imgPlaceholder(),
                      )
                    : _imgPlaceholder(),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pharmacy.name,
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kTextDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: kTextLight),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${pharmacy.governorate} — ${pharmacy.city}',
                            style: GoogleFonts.cairo(
                                fontSize: 12, color: kTextLight),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    StatusBadge(pharmacy.status),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: accentColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        color: const Color(0xFF10B981).withOpacity(0.08),
        child: const Icon(Icons.local_pharmacy_rounded,
            color: Color(0xFF10B981), size: 36),
      );
}