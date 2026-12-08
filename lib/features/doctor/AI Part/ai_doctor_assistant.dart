import 'package:flutter/material.dart';
import 'scan_requests_service.dart';
import 'scan_request_details_page.dart';
import 'direct_analysis_page.dart';

class AiDoctorAssistant extends StatefulWidget {
  const AiDoctorAssistant({super.key});

  @override
  State<AiDoctorAssistant> createState() => _AiDoctorAssistantState();
}

class _AiDoctorAssistantState extends State<AiDoctorAssistant>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 56, 130, 210),
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 40, 127, 221),
          elevation: 0,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF82).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.smart_toy,
                    color: Color(0xFF4CAF82), size: 22),
              ),
              const SizedBox(width: 10),
              const Text(
                'مساعد الطبيب الذكي',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2A3A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: const Color(0xFF4CAF82),
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white38,
                labelStyle: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                ),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment, size: 18),
                        SizedBox(width: 6),
                        Text('طلبات المرضى'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.biotech, size: 18),
                        SizedBox(width: 6),
                        Text('تحليل مباشر'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: const [
            _ScanRequestsTab(),
            DirectAnalysisPage(),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Tab 1 — Scan Requests
// ═══════════════════════════════════════════════════════════════

class _ScanRequestsTab extends StatefulWidget {
  const _ScanRequestsTab();

  @override
  State<_ScanRequestsTab> createState() => _ScanRequestsTabState();
}

class _ScanRequestsTabState extends State<_ScanRequestsTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _requests = [];
  String _filterStatus = '';

  final List<Map<String, String>> _statusFilters = [
    {'key': '', 'label': 'الكل'},
    {'key': 'Pending', 'label': 'انتظار'},
    {'key': 'Uploaded', 'label': 'مرفوعة'},
    {'key': 'Approved', 'label': 'مقبولة'},
    {'key': 'Analyzed', 'label': 'محللة'},
    {'key': 'Rejected', 'label': 'مرفوضة'},
    {'key': 'Cancelled', 'label': 'ملغية'},
  ];

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    // ✅ Fix 1: check mounted before setState at the start
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final res = await ScanRequestsService.getAllRequests(
        status: _filterStatus.isEmpty ? null : _filterStatus,
      );

      // ✅ Fix 2: check mounted after every await
      if (!mounted) return;

      if (res['iSucsses'] == true) {
        setState(() {
          _requests = List<Map<String, dynamic>>.from(res['obj'] ?? []);
        });
      }
    } catch (_) {
      // silent — user sees empty state
    } finally {
      // ✅ Fix 3: check mounted in finally too
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildFilterBar(),
        Expanded(
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: Color(0xFF4CAF82)))
              : _requests.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: const Color(0xFF4CAF82),
                      backgroundColor: const Color(0xFF1E2A3A),
                      onRefresh: _loadRequests,
                      child: ListView.builder(
                        padding:
                            const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _requests.length,
                        itemBuilder: (_, i) => _RequestCard(
                            data: _requests[i],
                            onRefresh: _loadRequests),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      height: 46,
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _statusFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = _statusFilters[i];
          final selected = _filterStatus == f['key'];
          return GestureDetector(
            onTap: () {
              if (!mounted) return;
              setState(() => _filterStatus = f['key']!);
              _loadRequests();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF4CAF82)
                    : const Color(0xFF1E2A3A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF4CAF82)
                      : Colors.white12,
                ),
              ),
              child: Text(
                f['label']!,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white54,
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight:
                      selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inbox_outlined,
              color: Colors.white12, size: 72),
          const SizedBox(height: 16),
          const Text(
            'لا توجد طلبات',
            style: TextStyle(
                color: Colors.white38,
                fontFamily: 'Cairo',
                fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _loadRequests,
            icon: const Icon(Icons.refresh,
                color: Color(0xFF4CAF82), size: 18),
            label: const Text('تحديث',
                style: TextStyle(
                    color: Color(0xFF4CAF82), fontFamily: 'Cairo')),
          ),
        ],
      ),
    );
  }
}

// ─── Request Card ──────────────────────────────────────────────────────────

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onRefresh;

  const _RequestCard({required this.data, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final status = data['status']?.toString() ?? '';
    final aiModel = data['aiModelType'];
    final patientName = data['patientName']?.toString() ?? '-';
    final imagesCount = data['imagesCount'] ?? 0;
    final hasReport = data['hasReport'] ?? false;
    final expDate = data['expirationDate'];

    final statusInfo = _statusInfo(status);

    return GestureDetector(
      onTap: () async {
        final refreshNeeded = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => ScanRequestDetailsPage(
              scanRequestId: data['scanRequestId']?.toString() ?? '',
              patientName: patientName,
            ),
          ),
        );
        if (refreshNeeded == true) onRefresh();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2A3A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: (statusInfo['color'] as Color).withOpacity(0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor:
                      const Color(0xFF4CAF82).withOpacity(0.12),
                  child: Text(
                    patientName.isNotEmpty
                        ? patientName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Color(0xFF4CAF82),
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patientName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _translateModel(aiModel),
                        style: const TextStyle(
                            color: Colors.white54,
                            fontFamily: 'Cairo',
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _statusChip(status, statusInfo),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                _metaItem(Icons.image_outlined, '$imagesCount صورة'),
                const SizedBox(width: 16),
                if (hasReport)
                  _metaItem(Icons.check_circle_outline, 'تقرير منشور',
                      color: const Color(0xFF4CAF82)),
                if (expDate != null) ...[
                  const SizedBox(width: 16),
                  _metaItem(Icons.calendar_today_outlined,
                      expDate.toString().substring(0, 10)),
                ],
                const Spacer(),
                const Icon(Icons.arrow_back_ios,
                    color: Colors.white24, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaItem(IconData icon, String label, {Color? color}) {
    final c = color ?? Colors.white38;
    return Row(
      children: [
        Icon(icon, color: c, size: 14),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: c, fontFamily: 'Cairo', fontSize: 12)),
      ],
    );
  }

  Widget _statusChip(String status, Map<String, dynamic> info) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (info['color'] as Color).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: info['color'] as Color),
      ),
      child: Text(
        info['label'] as String,
        style: TextStyle(
          color: info['color'] as Color,
          fontFamily: 'Cairo',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Map<String, dynamic> _statusInfo(String status) {
    const map = <String, Map<String, dynamic>>{
      'Pending': {'label': 'انتظار', 'color': Colors.orange},
      'Uploaded': {'label': 'مرفوعة', 'color': Colors.blue},
      'Approved': {'label': 'مقبولة', 'color': Color(0xFF4CAF82)},
      'Analyzed': {'label': 'محللة', 'color': Colors.purple},
      'Rejected': {'label': 'مرفوضة', 'color': Colors.red},
      'Cancelled': {'label': 'ملغية', 'color': Colors.grey},
      'Published': {'label': 'منشورة', 'color': Color(0xFF4CAF82)},
    };
    return map[status] ??
        {
          'label': status.isEmpty ? 'غير محدد' : status,
          'color': Colors.grey
        };
  }

  String _translateModel(dynamic model) {
    final m = model?.toString() ?? '';
    const intMap = <String, String>{
      '0': 'كشف ورم المخ',
      '1': 'تصنيف سرطان الجلد',
      '2': 'أشعة الصدر',
      '3': 'تحليل CBC الدم',
    };
    const nameMap = <String, String>{
      'BrainTumorDetection': 'كشف ورم المخ',
      'SkinCancerClassification': 'تصنيف سرطان الجلد',
      'ChestRayClassifcation': 'أشعة الصدر',
      'ChestXRay': 'أشعة الصدر',
      'CBCBloodTest': 'تحليل CBC الدم',
    };
    return nameMap[m] ??
        intMap[m] ??
        (m.isEmpty ? 'غير محدد' : m);
  }
}