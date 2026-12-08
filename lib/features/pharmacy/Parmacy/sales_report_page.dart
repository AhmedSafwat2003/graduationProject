import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';

/// تقرير المبيعات — مرتبط بـ:
///   GET /api/Pharmacy/GetSalesReport?pharmacyId=
class SalesReportPage extends StatefulWidget {
  final String pharmacyId;
  const SalesReportPage({Key? key, required this.pharmacyId})
      : super(key: key);

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  late Future<SalesReport> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = PharmacyApiService.getSalesReport(widget.pharmacyId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('تقرير المبيعات',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: FutureBuilder<SalesReport>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.red, size: 48),
                  const SizedBox(height: 12),
                  Text('${snap.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: Text('لا توجد بيانات'));
          }

          final r = snap.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── بانر المبيعات ────────────────────────────
                _SalesBanner(),
                const SizedBox(height: 20),

                // ── بطاقات المبيعات ──────────────────────────
                _SalesCard(
                  label: 'مبيعات اليوم',
                  value: r.dailySales,
                  icon: Icons.today_outlined,
                  color: const Color(0xFF1A73E8),
                ),
                const SizedBox(height: 12),
                _SalesCard(
                  label: 'مبيعات الأسبوع',
                  value: r.weeklySales,
                  icon: Icons.date_range_outlined,
                  color: const Color(0xFF9C27B0),
                ),
                const SizedBox(height: 12),
                _SalesCard(
                  label: 'مبيعات الشهر',
                  value: r.monthlySales,
                  icon: Icons.calendar_month_outlined,
                  color: const Color(0xFF43A047),
                ),

                // ── الأدوية الأكثر مبيعاً ────────────────────
                if (r.topDrugs.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const Text('الأدوية الأكثر مبيعاً',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...r.topDrugs.asMap().entries.map(
                        (e) => _DrugCard(
                            rank: e.key + 1, drug: e.value),
                      ),
                ],

                // ── ساعات الذروة ─────────────────────────────
                if (r.peakHours.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const Text('ساعات الذروة',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _PeakHoursChart(peakHours: r.peakHours),
                ],

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Sub-widgets
// ─────────────────────────────────────────────────────────────

class _SalesBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF43A047), Color(0xFF1B5E20)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF43A047).withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6)),
        ],
      ),
      child: const Row(
        children: [
          Icon(Icons.bar_chart_rounded, color: Colors.white, size: 44),
          SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ملخص المبيعات',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              Text('إجمالي أداء صيدليتك',
                  style:
                      TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalesCard extends StatelessWidget {
  final String label;
  final num value;
  final IconData icon;
  final Color color;
  const _SalesCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  'EGP ${value.toStringAsFixed(2)}',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrugCard extends StatelessWidget {
  final int rank;
  final TopDrug drug;
  const _DrugCard({required this.rank, required this.drug});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFE8F5E9),
            child: Text('$rank',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF43A047),
                    fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(drug.productName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  'الكمية: ${drug.totalQuantitySold}  •  الإيراد: EGP ${drug.totalRevenue}',
                  style: const TextStyle(
                      fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeakHoursChart extends StatelessWidget {
  final List<PeakHour> peakHours;
  const _PeakHoursChart({required this.peakHours});

  @override
  Widget build(BuildContext context) {
    final maxOrders = peakHours
        .map((e) => e.totalOrders)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: peakHours.map((ph) {
          final ratio = maxOrders > 0 ? ph.totalOrders / maxOrders : 0.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    '${ph.hour.toString().padLeft(2, '0')}:00',
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 13),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 16,
                      backgroundColor: const Color(0xFFF0F0F0),
                      valueColor: const AlwaysStoppedAnimation(
                          Color(0xFF1A73E8)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${ph.totalOrders}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}