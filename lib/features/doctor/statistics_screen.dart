import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:graduation_project/features/doctor/doctor_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';


// Model للإحصائيات العامة
class StatisticsSummary {
  final double income;
  final double incomeChange;
  final int patients;
  final double patientsChange;
  final int appointments;
  final double appointmentsChange;
  final double rating;
  final double ratingChange;

  StatisticsSummary({
    required this.income,
    required this.incomeChange,
    required this.patients,
    required this.patientsChange,
    required this.appointments,
    required this.appointmentsChange,
    required this.rating,
    required this.ratingChange,
  });

  factory StatisticsSummary.fromJson(Map<String, dynamic> json) {
    return StatisticsSummary(
      income: (json['income'] ?? 0).toDouble(),
      incomeChange: (json['income_change'] ?? 0).toDouble(),
      patients: json['patients'] ?? 0,
      patientsChange: (json['patients_change'] ?? 0).toDouble(),
      appointments: json['appointments'] ?? 0,
      appointmentsChange: (json['appointments_change'] ?? 0).toDouble(),
      rating: (json['rating'] ?? 0).toDouble(),
      ratingChange: (json['rating_change'] ?? 0).toDouble(),
    );
  }
}

// Model لمؤشر الأداء
class PerformanceMetric {
  final String name;
  final String value;
  final double percentage;
  final Color color;

  PerformanceMetric({
    required this.name,
    required this.value,
    required this.percentage,
    required this.color,
  });
}

// Model للخدمة
class TopService {
  final int rank;
  final String name;
  final int count;
  final double revenue;

  TopService({
    required this.rank,
    required this.name,
    required this.count,
    required this.revenue,
  });
}

// Model للرؤية
class Insight {
  final String icon;
  final String title;
  final String description;

  Insight({
    required this.icon,
    required this.title,
    required this.description,
  });
}

// صفحة الإحصائيات
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final Color primaryColor = const Color(0xFF667EEA);
  final Color secondaryColor = const Color(0xFF764BA2);

  String _selectedPeriod = 'هذا الأسبوع';
  final List<String> _periods = ['اليوم', 'هذا الأسبوع', 'هذا الشهر', 'هذا العام'];

  StatisticsSummary? _summary;
  List<PerformanceMetric> _metrics = [];
  List<TopService> _topServices = [];
  List<Insight> _insights = [];
  Map<String, double> _weeklyData = {};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // جلب الإحصائيات من الـ API
      final result = await DoctorApiService.getWithAuth('/doctor/statistics');

      if (result['success']) {
        final data = result['data'];
        setState(() {
          _summary = StatisticsSummary.fromJson(data['summary'] ?? {});
          _isLoading = false;
        });
      } else {
        _loadDemoData();
      }
    } catch (e) {
      print('Error: $e');
      _loadDemoData();
    }
  }

  void _loadDemoData() {
    setState(() {
      _summary = StatisticsSummary(
        income: 28500,
        incomeChange: 12.5,
        patients: 145,
        patientsChange: 8.3,
        appointments: 87,
        appointmentsChange: 15.2,
        rating: 4.8,
        ratingChange: 0.2,
      );

      _metrics = [
        PerformanceMetric(
          name: 'معدل الحضور',
          value: '92%',
          percentage: 92,
          color: primaryColor,
        ),
        PerformanceMetric(
          name: 'رضا المرضى',
          value: '96%',
          percentage: 96,
          color: primaryColor,
        ),
        PerformanceMetric(
          name: 'متوسط وقت الانتظار',
          value: '15 دقيقة',
          percentage: 75,
          color: const Color(0xFF10B981),
        ),
        PerformanceMetric(
          name: 'معدل العودة للزيارة',
          value: '78%',
          percentage: 78,
          color: primaryColor,
        ),
      ];

      _topServices = [
        TopService(rank: 1, name: 'الكشف العام', count: 45, revenue: 9000),
        TopService(rank: 2, name: 'الاستشارة الفيديو', count: 32, revenue: 4800),
        TopService(rank: 3, name: 'المتابعة الدورية', count: 28, revenue: 5600),
      ];

      _insights = [
        Insight(
          icon: '📈',
          title: 'ارتفاع في الطلب',
          description: 'المواعيد المسائية (5-8م) هي الأكثر طلباً بنسبة 45%',
        ),
        Insight(
          icon: '⏰',
          title: 'تحسين وقت الانتظار',
          description: 'متوسط وقت الانتظار انخفض 20% مقارنة بالشهر الماضي',
        ),
        Insight(
          icon: '🎯',
          title: 'فرصة نمو',
          description: 'زيادة الاستشارات الفيديو يمكن أن ترفع الدخل بنسبة 15%',
        ),
      ];

      _weeklyData = {
        'السبت': 60,
        'الأحد': 75,
        'الاثنين': 85,
        'الثلاثاء': 50,
        'الأربعاء': 90,
        'الخميس': 80,
        'الجمعة': 40,
      };

      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildPeriodSelector(),
                            const SizedBox(height: 20),
                            if (_summary != null) _buildSummaryCards(),
                            const SizedBox(height: 20),
                            _buildWeeklyChart(),
                            const SizedBox(height: 20),
                            _buildPerformanceSection(),
                            const SizedBox(height: 20),
                            _buildTopServices(),
                            const SizedBox(height: 20),
                            _buildReviewsSection(),
                            const SizedBox(height: 20),
                            _buildInsightsSection(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryColor, secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الإحصائيات والتقارير',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'تتبع أداءك ونموك',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () {},
            child: Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.filter_list, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: _periods.map((period) {
          final isSelected = _selectedPeriod == period;
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedPeriod = period;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]
                      : null,
                ),
                child: Text(
                  period,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? primaryColor : const Color(0xFF718096),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.1,
      children: [
        _buildSummaryCard(
          '💰',
          '${_summary!.income.toStringAsFixed(0)} ج',
          'الدخل الإجمالي',
          _summary!.incomeChange,
          const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)]),
        ),
        _buildSummaryCard(
          '👥',
          '${_summary!.patients}',
          'عدد المرضى',
          _summary!.patientsChange,
          const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
        ),
        _buildSummaryCard(
          '📅',
          '${_summary!.appointments}',
          'المواعيد',
          _summary!.appointmentsChange,
          const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
        ),
        _buildSummaryCard(
          '⭐',
          _summary!.rating.toStringAsFixed(1),
          'التقييم',
          _summary!.ratingChange,
          const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)]),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String icon,
    String value,
    String label,
    double change,
    Gradient gradient,
  ) {
    final isPositive = change >= 0;
    
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                size: 12,
                color: Colors.white.withOpacity(0.9),
              ),
              const SizedBox(width: 3),
              Text(
                '${change.abs().toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'أداء هذا الأسبوع',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                ),
              ),
              Row(
                children: [
                  _buildLegendItem(primaryColor, 'المواعيد'),
                  const SizedBox(width: 12),
                  _buildLegendItem(const Color(0xFF10B981), 'الدخل (آلاف)'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final days = _weeklyData.keys.toList();
                        if (value.toInt() < days.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              days[value.toInt()],
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF718096),
                              ),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: _weeklyData.entries.map((entry) {
                  final index = _weeklyData.keys.toList().indexOf(entry.key);
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value,
                        color: primaryColor,
                        width: 12,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: entry.value - 5,
                        color: const Color(0xFF10B981),
                        width: 12,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
        ),
      ],
    );
  }

  Widget _buildPerformanceSection() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📈 مؤشرات الأداء',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 15),
          ..._metrics.map((metric) => _buildMetricItem(metric)).toList(),
        ],
      ),
    );
  }

  Widget _buildMetricItem(PerformanceMetric metric) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                metric.name,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF2D3748),
                ),
              ),
              Text(
                metric.value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: metric.percentage / 100,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation(metric.color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopServices() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🏆 الخدمات الأكثر طلباً',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 15),
          ..._topServices.map((service) => _buildServiceItem(service)).toList(),
        ],
      ),
    );
  }

  Widget _buildServiceItem(TopService service) {
    Color rankColor;
    if (service.rank == 1) {
      rankColor = const Color(0xFFFFD700);
    } else if (service.rank == 2) {
      rankColor = const Color(0xFFC0C0C0);
    } else {
      rankColor = const Color(0xFFCD7F32);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: rankColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${service.rank}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${service.count} حالة هذا الأسبوع',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF718096),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${service.revenue.toStringAsFixed(0)} ج',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '⭐ التقييمات والمراجعات',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const Text(
                    '4.8',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  const Text(
                    '★★★★★',
                    style: TextStyle(fontSize: 16, color: Color(0xFFFBBF24)),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'من 234 مراجعة',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _buildRatingBar('5★', 198, 234),
                    _buildRatingBar('4★', 24, 234),
                    _buildRatingBar('3★', 8, 234),
                    _buildRatingBar('2★', 3, 234),
                    _buildRatingBar('1★', 1, 234),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingBar(String label, int count, int total) {
    final percentage = (count / total * 100);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: percentage / 100,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFBBF24)),
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 25,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsSection() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '💡 رؤى وتوصيات',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 15),
          ..._insights.map((insight) => _buildInsightItem(insight)).toList(),
        ],
      ),
    );
  }

  Widget _buildInsightItem(Insight insight) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primaryColor.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(insight.icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  insight.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF718096),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}