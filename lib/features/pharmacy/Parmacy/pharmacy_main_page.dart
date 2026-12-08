import 'dart:convert';
import 'package:flutter/material.dart';
import 'pharmacy_dashboard_page.dart';
import 'prescriptions_page.dart';
import 'notifications_page.dart';
import 'chat_conversations_page.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/notification_api_service.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';

class PharmacyMainPage extends StatefulWidget {
  final String pharmacyId;
  final String currentUserId;

  const PharmacyMainPage({
    Key? key,
    required this.pharmacyId,
    required this.currentUserId,
  }) : super(key: key);

  @override
  State<PharmacyMainPage> createState() => _PharmacyMainPageState();
}

class _PharmacyMainPageState extends State<PharmacyMainPage>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  int _unreadNotifCount = 0;
  List<Prescription> _prescriptions = [];
  bool _prescriptionsLoading = true;

  // ✅ هيتملى تلقائياً من الـ JWT token
  String _currentUserId = '';

  late AnimationController _fabAnimController;

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // ✅ جيب الـ ID أولاً من الـ token
    _loadCurrentUserId();
    _loadUnreadCount();
    _loadPrescriptions();
    // ❌ مفيش _pages هنا خالص
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    super.dispose();
  }

  // ✅ جيب currentUserId من JWT token تلقائياً
  Future<void> _loadCurrentUserId() async {
    // لو اتبعت من برا استخدمه مباشرة
    if (widget.currentUserId.isNotEmpty) {
      setState(() => _currentUserId = widget.currentUserId);
      return;
    }
    try {
      final token = await PharmacyAuthenticationApiService.getAccessToken();
      if (token == null || token.isEmpty) return;

      final parts = token.split('.');
      if (parts.length != 3) return;

      final payload = base64Url.normalize(parts[1]);
      final data = jsonDecode(utf8.decode(base64Url.decode(payload)))
          as Map<String, dynamic>;

      final id = data[
              'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'] ??
          data['sub'] ??
          data['userId'] ??
          '';

      if (mounted && id.toString().isNotEmpty) {
        setState(() => _currentUserId = id.toString());
        debugPrint('✅ currentUserId: $_currentUserId');
      }
    } catch (e) {
      debugPrint('❌ خطأ في جلب userId: $e');
    }
  }

  void _goToTab(int index) => setState(() => _selectedIndex = index);

  Future<void> _loadUnreadCount() async {
    final count = await NotificationApiService.getUnreadCount();
    if (mounted) setState(() => _unreadNotifCount = count);
  }

  Future<void> _loadPrescriptions() async {
    setState(() => _prescriptionsLoading = true);
    try {
      final list =
          await PharmacyApiService.getPrescriptions(widget.pharmacyId);
      if (mounted) setState(() => _prescriptions = list.cast<Prescription>());
    } catch (e) {
      debugPrint('Prescriptions load error: $e');
    } finally {
      if (mounted) setState(() => _prescriptionsLoading = false);
    }
  }

  // ─── الصفحة الرئيسية ─────────────────────────────────────────
  Widget _buildHomeTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: RefreshIndicator(
        color: const Color(0xFF1A73E8),
        onRefresh: () async {
          await _loadPrescriptions();
          await _loadUnreadCount();
        },
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              backgroundColor: const Color(0xFF1A73E8),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              // زر الإشعارات مع badge
                              Stack(
                                children: [
                                  IconButton(
                                    onPressed: () => _goToTab(2),
                                    icon: const Icon(
                                        Icons.notifications_outlined,
                                        color: Colors.white,
                                        size: 28),
                                  ),
                                  if (_unreadNotifCount > 0)
                                    Positioned(
                                      right: 6,
                                      top: 6,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle),
                                        child: Text(
                                          '$_unreadNotifCount',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              // اسم الصيدلية
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'لوحة تحكم الصيدلية',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                  Text(
                                    'أهلاً بك 👋',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── إحصائيات سريعة ────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                child: _buildQuickStats(),
              ),
            ),

            // ── الروشتات الحديثة ──────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => _goToTab(1),
                      child: const Text('عرض الكل',
                          style: TextStyle(
                              color: Color(0xFF1A73E8), fontSize: 13)),
                    ),
                    const Text(
                      'الروشتات الحديثة',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1F36)),
                    ),
                  ],
                ),
              ),
            ),

            // ── قائمة الروشتات ────────────────────────────────────
            if (_prescriptionsLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (_prescriptions.isEmpty)
              SliverToBoxAdapter(child: _buildEmptyPrescriptions())
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final list = _prescriptions.take(5).toList();
                    if (i >= list.length) return null;
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: _buildPrescriptionCard(list[i]),
                    );
                  },
                  childCount: _prescriptions.take(5).length,
                ),
              ),

            // ── روابط سريعة ──────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildQuickActions(),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }

  // ── إحصائيات سريعة ────────────────────────────────────────────
  Widget _buildQuickStats() {
    final pending = _prescriptions
        .where((p) => p.status.toLowerCase() == 'pending')
        .length;
    final confirmed = _prescriptions
        .where((p) => p.status.toLowerCase() == 'confirmed')
        .length;
    final rejected = _prescriptions
        .where((p) => p.status.toLowerCase() == 'rejected')
        .length;

    return Row(
      children: [
        _statCard('قيد الانتظار', '$pending', const Color(0xFFFF9800),
            Icons.hourglass_empty_rounded),
        const SizedBox(width: 10),
        _statCard('مؤكدة', '$confirmed', const Color(0xFF4CAF50),
            Icons.check_circle_outline),
        const SizedBox(width: 10),
        _statCard('مرفوضة', '$rejected', const Color(0xFFF44336),
            Icons.cancel_outlined),
      ],
    );
  }

  Widget _statCard(
      String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style:
                    const TextStyle(fontSize: 10, color: Colors.grey),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ── كارد روشتة في الهوم ───────────────────────────────────────
  Widget _buildPrescriptionCard(Prescription p) {
    final color = _statusColor(p.status);
    return GestureDetector(
      onTap: () => _goToTab(1),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(right: BorderSide(color: color, width: 4)),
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusAr(p.status),
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        _formatDate(p.createdAt),
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  if (p.notes != null && p.notes!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      p.notes!,
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black87),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (p.pharmacyNotes != null &&
                      p.pharmacyNotes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'ردنا: ${p.pharmacyNotes}',
                      style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF1A73E8),
                          fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // صورة الروشتة
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                p.prescriptionImg,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.image, color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPrescriptions() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.description_outlined, size: 52, color: Colors.grey),
          SizedBox(height: 10),
          Text('لا توجد روشتات حتى الآن',
              style: TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  // ── روابط سريعة ───────────────────────────────────────────────
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'وصول سريع',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1F36)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _quickActionCard(
              icon: Icons.chat_bubble_outline,
              label: 'المحادثات',
              color: const Color(0xFF9C27B0),
              onTap: () => _goToTab(3),
            ),
            const SizedBox(width: 12),
            _quickActionCard(
              icon: Icons.notifications_outlined,
              label: 'الإشعارات',
              color: const Color(0xFF1A73E8),
              badge: _unreadNotifCount,
              onTap: () => _goToTab(2),
            ),
            const SizedBox(width: 12),
            _quickActionCard(
              icon: Icons.description_outlined,
              label: 'الروشتات',
              color: const Color(0xFF4CAF50),
              onTap: () => _goToTab(1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  if (badge > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle),
                        child: Text('$badge',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1F36))),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────
  static Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return const Color(0xFFFF9800);
      case 'confirmed':
        return const Color(0xFF4CAF50);
      case 'rejected':
        return const Color(0xFFF44336);
      default:
        return Colors.grey;
    }
  }

  static String _statusAr(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return 'قيد الانتظار';
      case 'confirmed':
        return 'مؤكدة';
      case 'rejected':
        return 'مرفوضة';
      default:
        return s;
    }
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  // ── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // ✅ pages هنا في build() مش initState
    // عشان _currentUserId يكون متاح بعد _loadCurrentUserId()
    final pages = [
      _buildHomeTab(),
      PrescriptionsPage(
        pharmacyId: widget.pharmacyId,
        currentUserId: _currentUserId, // ✅ هيبقى صح بعد اللود
      ),
      const NotificationsPage(),
      ChatConversationsPage(
        currentUserId: _currentUserId, // ✅ نفس الشيء
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 12,
                offset: Offset(0, -3)),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF1A73E8),
          unselectedItemColor: Colors.grey,
          backgroundColor: Colors.white,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined),
              activeIcon: Icon(Icons.description),
              label: 'الروشتات',
            ),
            // ✅ badge على أيقونة الإشعارات
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  const Icon(Icons.notifications_outlined),
                  if (_unreadNotifCount > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
              activeIcon: const Icon(Icons.notifications),
              label: 'الإشعارات',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: 'الشات',
            ),
          ],
        ),
      ),
    );
  }
}