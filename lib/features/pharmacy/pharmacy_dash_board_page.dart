import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dashboard_api_service.dart';

class PharmacyDashboardPage extends StatefulWidget {
  final String pharmacyId;
  const PharmacyDashboardPage({super.key, required this.pharmacyId});

  @override
  State<PharmacyDashboardPage> createState() => _PharmacyDashboardPageState();
}

class _PharmacyDashboardPageState extends State<PharmacyDashboardPage> {
  bool _isLoading = true;
  String _errorMsg = '';

  // ✅ بيانات الداش بورد من /api/Pharmacy/dashboard/{id}
  int _pendingOrders = 0;
  int _lowStockCount = 0;
  double _todaySales = 0;
  int _totalInventory = 0;
  double _averageRating = 0;

  // ✅ بيانات الصيدلية من /api/Pharmacy/profile
  String _pharmacyName = '';
  String _pharmacyStatus = '';
  String _pharmacyImg = '';
  String _pharmacyPhone = '';
  String _pharmacyCity = '';
  String _pharmacyGov = '';
  String _pharmacyAddress = '';
  String _pharmacyLicense = '';
  double _rattingAverage = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void didUpdateWidget(PharmacyDashboardPage old) {
    super.didUpdateWidget(old);
    if (old.pharmacyId != widget.pharmacyId && widget.pharmacyId.isNotEmpty) {
      _loadAll();
    }
  }

  Future<void> _loadAll() async {
    if (widget.pharmacyId.isEmpty) return;
    setState(() {
      _isLoading = true;
      _errorMsg = '';
    });
    try {
      // ✅ نجيب الداش بورد والبروفايل في نفس الوقت
      final results = await Future.wait([
        PharmacyDashboardApiService.getDashboard(widget.pharmacyId),
        PharmacyDashboardApiService.getMyProfile(),
      ]);
      if (!mounted) return;

      final dash = results[0];
      final prof = results[1];

      if (dash['success']) {
        final d = dash['data'] as Map<String, dynamic>;
        _pendingOrders = (d['pendingOrders'] ?? 0) as int;
        _lowStockCount = (d['lowStockCount'] ?? 0) as int;
        _todaySales = (d['todaySales'] ?? 0).toDouble();
        _totalInventory = (d['totalInventory'] ?? 0) as int;
        _averageRating = (d['averageRating'] ?? 0).toDouble();
      }

      if (prof['success']) {
        final p = prof['data'] as Map<String, dynamic>;
        _pharmacyName = p['name'] ?? '';
        // profile endpoint لا يرجع status — نستخدم rattingAverage بدلاً منه
        _pharmacyImg = p['realImg'] ?? '';
        _pharmacyPhone = p['phone'] ?? '';
        _pharmacyCity = p['city'] ?? '';
        _pharmacyGov = p['governorate'] ?? '';
        _pharmacyAddress = p['address'] ?? '';
        _pharmacyLicense = p['pharmacyLicense'] ?? '';
        _rattingAverage = (p['rattingAverage'] ?? 0).toDouble();
      }

      setState(() => _isLoading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMsg = 'حدث خطأ في جلب البيانات';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('تسجيل الخروج',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content:
            Text('هل تريد تسجيل الخروج؟', style: GoogleFonts.cairo()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  Text('خروج', style: GoogleFonts.cairo(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await PharmacyApiService.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: RefreshIndicator(
        color: const Color(0xFF0165FB),
        onRefresh: _loadAll,
        child: CustomScrollView(
          slivers: [
            // ══ Header ══
            SliverAppBar(
              expandedHeight: 190,
              pinned: true,
              backgroundColor: const Color(0xFF0165FB),
              elevation: 0,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: _logout,
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0165FB), Color(0xFF013FC0)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 50, 20, 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('مرحباً،',
                                    style: GoogleFonts.cairo(
                                        color: Colors.white70, fontSize: 14)),
                                Text(
                                  _pharmacyName.isEmpty
                                      ? 'الصيدلية'
                                      : _pharmacyName,
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                // ✅ lowStockCount warning badge
                                if (_lowStockCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.orange.shade300,
                                          width: 1),
                                    ),
                                    child: Text(
                                      '⚠️ $_lowStockCount أدوية مخزونها منخفض',
                                      style: GoogleFonts.cairo(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          CircleAvatar(
                            radius: 38,
                            backgroundColor: Colors.white.withOpacity(0.2),
                            backgroundImage: _pharmacyImg.isNotEmpty
                                ? NetworkImage(_pharmacyImg)
                                : null,
                            child: _pharmacyImg.isEmpty
                                ? const Icon(Icons.store,
                                    color: Colors.white, size: 32)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ══ Body ══
            SliverToBoxAdapter(
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFF0165FB))),
                    )
                  : _errorMsg.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(40),
                          child: Center(
                            child: Column(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: Colors.red, size: 48),
                                const SizedBox(height: 12),
                                Text(_errorMsg,
                                    style:
                                        GoogleFonts.cairo(color: Colors.red)),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _loadAll,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0165FB),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  child: Text('إعادة المحاولة',
                                      style: GoogleFonts.cairo(
                                          color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const SizedBox(height: 8),

                              // ══ Stats Grid ══
                              Text('إحصائيات اليوم',
                                  style: GoogleFonts.cairo(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87)),
                              const SizedBox(height: 12),

                              GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.3,
                                children: [
                                  _statCard(
                                    title: 'الطلبات المعلقة',
                                    value: '$_pendingOrders',
                                    icon: Icons.pending_actions,
                                    color: const Color(0xFFFF9800),
                                    bg: const Color(0xFFFFF3E0),
                                  ),
                                  _statCard(
                                    title: 'مخزون منخفض',
                                    value: '$_lowStockCount',
                                    icon: Icons.warning_amber_rounded,
                                    color: const Color(0xFFF44336),
                                    bg: const Color(0xFFFFEBEE),
                                    showAlert: _lowStockCount > 0,
                                  ),
                                  _statCard(
                                    title: 'مبيعات اليوم',
                                    value:
                                        '${_todaySales.toStringAsFixed(0)} ج.م',
                                    icon: Icons.attach_money,
                                    color: const Color(0xFF4CAF50),
                                    bg: const Color(0xFFE8F5E9),
                                  ),
                                  _statCard(
                                    title: 'إجمالي المخزون',
                                    value: '$_totalInventory',
                                    icon: Icons.inventory_2,
                                    color: const Color(0xFF0165FB),
                                    bg: const Color(0xFFE3F0FF),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // ══ Rating Card ══
                              _ratingCard(),

                              const SizedBox(height: 20),

                              // ══ Pharmacy Info Card ══
                              _infoCard(),

                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bg,
    bool showAlert = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: showAlert
            ? Border.all(color: Colors.red.shade200, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value,
                  style: GoogleFonts.cairo(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87)),
              Text(title,
                  style: GoogleFonts.cairo(
                      fontSize: 12, color: Colors.grey.shade600),
                  textAlign: TextAlign.right),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ratingCard() {
    // ✅ rattingAverage من الـ profile response
    final rating = _rattingAverage > 0 ? _rattingAverage : _averageRating;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0165FB), Color(0xFF013FC0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0165FB).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < rating.floor()
                        ? Icons.star
                        : (i < rating ? Icons.star_half : Icons.star_border),
                    color: Colors.amber,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${rating.toStringAsFixed(1)} / 5.0',
                style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('متوسط التقييم',
                  style: GoogleFonts.cairo(
                      color: Colors.white70, fontSize: 13)),
              Text(
                rating > 0 ? 'ممتاز!' : 'لا يوجد تقييم بعد',
                style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('بيانات الصيدلية',
              style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87)),
          const Divider(height: 20),
          if (_pharmacyPhone.isNotEmpty)
            _infoRow(Icons.phone, _pharmacyPhone),
          if (_pharmacyCity.isNotEmpty || _pharmacyGov.isNotEmpty)
            _infoRow(Icons.location_city,
                '${_pharmacyCity} — ${_pharmacyGov}'.trim()),
          if (_pharmacyAddress.isNotEmpty)
            _infoRow(Icons.home, _pharmacyAddress),
          if (_pharmacyLicense.isNotEmpty)
            _infoRow(Icons.verified, 'رخصة: $_pharmacyLicense'),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(text,
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(fontSize: 14, color: Colors.black87)),
          ),
          const SizedBox(width: 10),
          Icon(icon, size: 18, color: const Color(0xFF0165FB)),
        ],
      ),
    );
  }
}