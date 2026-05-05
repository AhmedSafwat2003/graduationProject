import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/tedical_tests/blood_test_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/tedical_tests/brain_scan_page.dart';


class MedicalTestsHomePage extends StatelessWidget {
  const MedicalTestsHomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(
          'الأشعة والتحاليل', 
          style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white
                  ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF0165FB),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              // عنوان ترحيبي
               Text(
                'اختر نوع الفحص',
                style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color.fromARGB(255, 0, 0, 0),
                  ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
               Text(
                'يمكنك رفع صور التحاليل أو الأشعة للحصول على تحليل دقيق',
                style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6B7290),
                  ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              
              // كارد تحاليل الدم
              _buildTestCard(
                context: context,
                title: 'قراءة تحاليل الدم', 
                subtitle: 'ارفع صورة أو ملف PDF لتحليل الدم',
                icon: Icons.bloodtype_rounded,
                color: const Color(0xFFE53E3E),
                gradientColors: [
                  const Color(0xFFE53E3E),
                  const Color(0xFFC53030),
                ],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BloodTestPage(),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 20),
              
              // كارد أشعة المخ
              _buildTestCard(
                context: context,
                title: 'تحليل أشعة المخ',
                subtitle: 'ارفع صور الأشعة للحصول على تحليل شامل',
                icon: Icons.psychology_rounded,
                color: const Color(0xFF3B82F6),
                gradientColors: [
                  const Color(0xFF3B82F6),
                  const Color(0xFF2563EB),
                ],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BrainScanPage(),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 20),
              
              // يمكن إضافة المزيد من أنواع الفحوصات هنا
              _buildTestCard(
                context: context,
                title: 'X-Ray أشعة',
                subtitle: '',
                icon: Icons.medical_information_rounded,
                color: const Color(0xFF9CA3AF),
                gradientColors: [
                  const Color(0xFF9CA3AF),
                  const Color(0xFF6B7280),
                ],
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('هذه الخدمة ستكون متاحة قريباً'),
                      backgroundColor: Color(0xFF3B82F6),
                    ),
                  );
                },
              ),
              
              const Spacer(),
              
              // ملاحظة في الأسفل
              // Container(
              //   padding: const EdgeInsets.all(16),
              //   decoration: BoxDecoration(
              //     color: const Color(0xFFEFF6FF),
              //     borderRadius: BorderRadius.circular(12),
              //     border: Border.all(
              //       color: const Color(0xFF3B82F6).withOpacity(0.3),
              //     ),
              //   ),
              //   child: Row(
              //     children: [
              //       const Icon(
              //         Icons.info_outline,
              //         color: Color(0xFF3B82F6),
              //         size: 24,
              //       ),
              //       const SizedBox(width: 12),
              //       Expanded(
              //         child: Text(
              //           'النتائج المعروضة هي لأغراض إرشادية فقط. استشر طبيبك للتشخيص الدقيق.',
              //           style: TextStyle(
              //             fontSize: 13,
              //             color: const Color(0xFF3B82F6).withOpacity(0.9),
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                icon,
                size: 40,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}