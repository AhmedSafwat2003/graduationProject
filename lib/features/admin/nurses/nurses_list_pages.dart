// lib/features/admin/nurses/pending_nurses_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';
import 'package:graduation_project/features/admin/services/admin_dashboard_service.dart';
import 'package:graduation_project/features/admin/widget/admin_widgets.dart';
import 'nurse_details_page.dart';

class PendingNursesPage extends StatefulWidget {
  const PendingNursesPage({super.key});

  @override
  State<PendingNursesPage> createState() => _PendingNursesPageState();
}

class _PendingNursesPageState extends State<PendingNursesPage> {
  List<NurseSummary> _nurses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getPendingNurses();
    if (mounted) setState(() { _nurses = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'طلبات الممرضين المعلقة'),
      body: _isLoading
          ? const LoadingWidget()
          : _nurses.isEmpty
              ? const EmptyState('لا يوجد ممرضون معلقون')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _nurses.length,
                    itemBuilder: (_, i) => _NurseCard(
                      nurse: _nurses[i],
                      isPending: true,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NurseDetailsPage(
                              nurseId:   _nurses[i].id,
                              isPending: true,
                            ),
                          ),
                        );
                        _load();
                      },
                    ),
                  ),
                ),
    );
  }
}

// ─────────────────────────────────────────────

class ConfirmedNursesPage extends StatefulWidget {
  const ConfirmedNursesPage({super.key});

  @override
  State<ConfirmedNursesPage> createState() => _ConfirmedNursesPageState();
}

class _ConfirmedNursesPageState extends State<ConfirmedNursesPage> {
  List<NurseSummary> _nurses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final data = await AdminDashboardService.getConfirmedNurses();
    if (mounted) setState(() { _nurses = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: adminAppBar(title: 'الممرضون المقبولون'),
      body: _isLoading
          ? const LoadingWidget()
          : _nurses.isEmpty
              ? const EmptyState('لا يوجد ممرضون مقبولون')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _nurses.length,
                    itemBuilder: (_, i) => _NurseCard(
                      nurse: _nurses[i],
                      isPending: false,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NurseDetailsPage(
                            nurseId:   _nurses[i].id,
                            isPending: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}

// ─── Shared nurse card ───

class _NurseCard extends StatelessWidget {
  final NurseSummary nurse;
  final bool isPending;
  final VoidCallback onTap;

  const _NurseCard({
    required this.nurse,
    required this.isPending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const nurseColor = Color(0xFF8B5CF6);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: nurseColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.health_and_safety_rounded,
                  color: nurseColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nurse.fullName,
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: kTextDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    nurse.email,
                    style: GoogleFonts.cairo(
                        fontSize: 12, color: kTextLight),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${nurse.age} سنة  •  ${nurse.gender}',
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: kTextLight),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isPending
                    ? kPending.withOpacity(0.1)
                    : kAccept.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isPending ? kPending : kAccept,
              ),
            ),
          ],
        ),
      ),
    );
  }
}