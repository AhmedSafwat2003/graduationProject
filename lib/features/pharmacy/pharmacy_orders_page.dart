import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dashboard_api_service.dart';

class PharmacyOrdersPage extends StatefulWidget {
  const PharmacyOrdersPage({super.key});

  @override
  State<PharmacyOrdersPage> createState() => _PharmacyOrdersPageState();
}

class _PharmacyOrdersPageState extends State<PharmacyOrdersPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _orders = [];
  String _selectedStatus = 'All'; // All | Pending | Completed | Cancelled

  static const _statuses = ['All', 'Pending', 'Completed', 'Cancelled'];

  static const _statusLabels = {
    'All': 'الكل',
    'Pending': 'معلق',
    'Completed': 'مكتمل',
    'Cancelled': 'ملغي',
  };

  static const _statusColors = {
    'Pending': Color(0xFFFF9800),
    'Completed': Color(0xFF4CAF50),
    'Cancelled': Color(0xFFF44336),
  };

  static const _statusBg = {
    'Pending': Color(0xFFFFF3E0),
    'Completed': Color(0xFFE8F5E9),
    'Cancelled': Color(0xFFFFEBEE),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    Map<String, dynamic> result;
    if (_selectedStatus == 'All') {
      result = await PharmacyDashboardApiService.getPharmacyOrders();
    } else {
      result = await PharmacyDashboardApiService.getPharmacyOrdersByStatus(_selectedStatus);
    }
    if (!mounted) return;
    if (result['success']) {
      final list = (result['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _orders = list;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      _snack(result['message'] ?? 'فشل تحميل الطلبات', err: true);
    }
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: err ? Colors.red : Colors.green,
      duration: const Duration(seconds: 2),
    ));
  }

  // ══════════════════════════════════════════════
  // Summary counts from loaded orders
  // ══════════════════════════════════════════════
  int get _pendingCount =>
      _orders.where((o) => o['status'] == 'Pending').length;
  int get _completedCount =>
      _orders.where((o) => o['status'] == 'Completed').length;
  double get _totalRevenue => _orders
      .where((o) => o['status'] == 'Completed')
      .fold(0.0, (sum, o) => sum + ((o['totalAmount'] ?? 0) as num).toDouble());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0165FB),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('الطلبات',
            style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 20)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // ══ Summary Strip ══
          Container(
            color: const Color(0xFF0165FB),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              children: [
                _summaryChip(
                  icon: Icons.pending_actions,
                  label: 'معلق',
                  value: '$_pendingCount',
                  color: Colors.orange,
                ),
                const SizedBox(width: 10),
                _summaryChip(
                  icon: Icons.check_circle_outline,
                  label: 'مكتمل',
                  value: '$_completedCount',
                  color: Colors.green,
                ),
                const SizedBox(width: 10),
                _summaryChip(
                  icon: Icons.attach_money,
                  label: 'إيرادات',
                  value: '${_totalRevenue.toStringAsFixed(0)} ج',
                  color: Colors.white,
                ),
              ],
            ),
          ),

          // ══ Filter Tabs ══
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: _statuses.reversed.map((s) {
                final isSelected = _selectedStatus == s;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_selectedStatus != s) {
                        setState(() => _selectedStatus = s);
                        _load();
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF0165FB)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _statusLabels[s]!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // ══ Count badge ══
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE3F0FF),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${_orders.length} طلب',
                    style: GoogleFonts.cairo(
                        color: const Color(0xFF0165FB),
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // ══ List ══
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF0165FB)))
                : _orders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined,
                                size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              'لا توجد طلبات',
                              style: GoogleFonts.cairo(
                                  color: Colors.grey.shade500, fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF0165FB),
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: _orders.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _orderCard(_orders[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _summaryChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
                Text(label,
                    style: GoogleFonts.cairo(
                        color: Colors.white70, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final status = order['status'] ?? 'Pending';
    final statusColor = _statusColors[status] ?? const Color(0xFF0165FB);
    final statusBg = _statusBg[status] ?? const Color(0xFFE3F0FF);
    final statusLabel = _statusLabels[status] ?? status;
    final orderId = (order['orderId'] ?? '').toString();
    final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;
    final totalAmount = (order['totalAmount'] ?? 0).toDouble();
    final invoiceId = order['invoiceId'];
    final invoiceTotal = (order['invoiceTotalAmount'] ?? 0).toDouble();
    final paymentStatus = order['paymentStatus'];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ══ Top row: ID + Status ══
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: statusBg, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: statusColor,
                      fontWeight: FontWeight.w700),
                ),
              ),
              // Order ID
              Row(
                children: [
                  Text(
                    '#$shortId...',
                    style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.receipt_outlined,
                      size: 18, color: Colors.grey.shade500),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // ══ Amount + Invoice ══
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Payment status
              if (paymentStatus != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: paymentStatus == 'Paid'
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    paymentStatus == 'Paid' ? 'مدفوع' : 'غير مدفوع',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: paymentStatus == 'Paid'
                          ? Colors.green.shade700
                          : Colors.orange.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                const SizedBox(),

              // Total amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${totalAmount.toStringAsFixed(2)} ج.م',
                    style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0165FB)),
                  ),
                  Text('إجمالي الطلب',
                      style: GoogleFonts.cairo(
                          fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
            ],
          ),

          // ══ Invoice row (if present) ══
          if (invoiceId != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${invoiceTotal.toStringAsFixed(2)} ج.م',
                    style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87),
                  ),
                  Row(
                    children: [
                      Text('الفاتورة',
                          style: GoogleFonts.cairo(
                              fontSize: 12, color: Colors.grey.shade600)),
                      const SizedBox(width: 4),
                      Icon(Icons.description_outlined,
                          size: 16, color: Colors.grey.shade500),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}