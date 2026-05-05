import 'package:flutter/material.dart';

class BloodTestResultPage extends StatelessWidget {
  final Map<String, dynamic> result;

  const BloodTestResultPage({
    Key? key,
    required this.result,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final results = result['results'] as List<dynamic>? ?? [];
    final summary = result['summary'] as Map<String, dynamic>? ?? {};
    final recommendations = result['recommendations'] as List<dynamic>? ?? [];
    final patientInfo = result['patient_info'] as Map<String, dynamic>? ?? {};

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'نتائج التحليل',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFE53E3E),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              // يمكنك إضافة وظيفة المشاركة هنا
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('سيتم إضافة خاصية المشاركة قريباً')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // معلومات المريض
                if (patientInfo.isNotEmpty) _buildPatientInfo(patientInfo),
                
                const SizedBox(height: 20),
                
                // ملخص النتائج
                if (summary.isNotEmpty) _buildSummaryCard(summary),
                
                const SizedBox(height: 20),
                
                // عنوان النتائج التفصيلية
                const Text(
                  'النتائج التفصيلية',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C5F8D),
                  ),
                ),
                
                const SizedBox(height: 15),
                
                // قائمة النتائج
                ...results.map((test) => _buildTestResultCard(test)).toList(),
                
                const SizedBox(height: 20),
                
                // التوصيات
                if (recommendations.isNotEmpty)
                  _buildRecommendationsCard(recommendations),
                
                const SizedBox(height: 20),
                
                // ملاحظات إضافية
                if (result['notes'] != null)
                  _buildNotesCard(result['notes'] as String),
                
                const SizedBox(height: 30),
                
                // زر حفظ أو طباعة
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('سيتم إضافة خاصية الحفظ قريباً')),
                    );
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('حفظ النتائج'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C5F8D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientInfo(Map<String, dynamic> patientInfo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.person_outline,
                color: Color(0xFFE53E3E),
                size: 24,
              ),
              SizedBox(width: 10),
              Text(
                'معلومات المريض',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C5F8D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _buildInfoRow('الاسم', patientInfo['name'] ?? 'غير متوفر'),
          _buildInfoRow('العمر', '${patientInfo['age'] ?? 'غير متوفر'} سنة'),
          _buildInfoRow('الجنس', patientInfo['gender'] ?? 'غير متوفر'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF2C5F8D),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(Map<String, dynamic> summary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE53E3E), Color(0xFFC53030)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE53E3E).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'الملخص العام',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem(
                'إجمالي الفحوصات',
                '${summary['total_tests'] ?? 0}',
                Icons.assignment_outlined,
              ),
              _buildSummaryItem(
                'طبيعي',
                '${summary['normal'] ?? 0}',
                Icons.check_circle_outline,
              ),
              _buildSummaryItem(
                'غير طبيعي',
                '${summary['abnormal'] ?? 0}',
                Icons.warning_amber_outlined,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              summary['overall_status'] ?? 'غير متوفر',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildTestResultCard(Map<String, dynamic> test) {
    Color statusColor = _getStatusColor(test['status_color']);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: statusColor.withOpacity(0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  test['test_name'] ?? 'غير متوفر',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C5F8D),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  test['status'] ?? 'غير متوفر',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTestDetail(
                  'القيمة',
                  '${test['value']} ${test['unit'] ?? ''}',
                ),
              ),
              Expanded(
                child: _buildTestDetail(
                  'المعدل الطبيعي',
                  test['normal_range'] ?? 'غير متوفر',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTestDetail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2C5F8D),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsCard(List<dynamic> recommendations) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFF3B82F6).withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                color: Color(0xFF3B82F6),
                size: 24,
              ),
              SizedBox(width: 10),
              Text(
                'التوصيات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C5F8D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ...recommendations.map((rec) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '• ',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF3B82F6),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Expanded(
                  child: Text(
                    rec.toString(),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildNotesCard(String notes) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE53E3E).withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.note_outlined,
                color: Color(0xFFE53E3E),
                size: 24,
              ),
              SizedBox(width: 10),
              Text(
                'ملاحظات إضافية',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C5F8D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            notes,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? colorName) {
    switch (colorName?.toLowerCase()) {
      case 'green':
        return const Color(0xFF10B981);
      case 'yellow':
      case 'orange':
        return const Color(0xFFF59E0B);
      case 'red':
        return const Color(0xFFE53E3E);
      default:
        return const Color(0xFF6B7280);
    }
  }
}