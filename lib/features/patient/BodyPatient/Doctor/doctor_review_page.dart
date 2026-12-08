// lib/features/patient/BodyPatient/Doctor/doctor_review_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

class DoctorReviewPage extends StatefulWidget {
  final String doctorId;
  final String doctorName;

  const DoctorReviewPage({
    super.key,
    required this.doctorId,
    required this.doctorName,
  });

  @override
  State<DoctorReviewPage> createState() => _DoctorReviewPageState();
}

class _DoctorReviewPageState extends State<DoctorReviewPage> {
  static const Color _p = Color(0xFF0165FB);
  
  int _selectedStars = 5; // الافتراضي 5 نجوم
  final _commentCtrl = TextEditingController();
  bool _isSubmitting = false;

  // تحويل الرقم إلى النص المطلوب في الـ API Query Parameter
  String get _ratingString {
    switch (_selectedStars) {
      case 1: return 'One';
      case 2: return 'Two';
      case 3: return 'Three';
      case 4: return 'Four';
      case 5: return 'Five';
      default: return 'Five';
    }
  }

  Future<void> _submitReview() async {
    final commentText = _commentCtrl.text.trim();
    if (commentText.isEmpty) {
      _showSnack('من فضلك اكتب تعليقاً أولاً قبل الإرسال', err: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 1. إرسال التقييم (Rate) ومعه الكومنت الأول
      final rateResult = await MedixApiService.makeDoctorRate(
        targetId: widget.doctorId,
        rating: _ratingString,
        comment: commentText,
      );

      // 2. إرسال التعليق (Comment) إلى الـ Endpoint الثانية لتوثيقه في قائ   مة التعليقات
      final commentResult = await MedixApiService.makeDoctorComment(
        targetId: widget.doctorId,
        comment: commentText,
      );

      if (rateResult['success'] == true && commentResult['success'] == true) {
        _showSuccessDialog();
      } else {
        String errorMsg = rateResult['message'] ?? commentResult['message'] ?? 'حدث خطأ أثناء حفظ التقييم';
        _showSnack(errorMsg, err: true);
      }
    } catch (e) {
      _showSnack('فشل الاتصال بالخادم، يرجى المحاولة لاحقاً', err: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo(color: Colors.white)),
      backgroundColor: err ? Colors.red.shade700 : const Color(0xFF10B981),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Center(child: Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 60)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('شكرًا لتقييمك!', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('تم حفظ تقييمك وتعليقك بنجاح ومشاركتهم مع الطبيب.', 
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600])),
            ],
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx); // قفل الديالوج
                  Navigator.pop(context, true); // الرجوع لصفحة المواعيد مع عمل refresh
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _p,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('حسناً', style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4FF),
        appBar: AppBar(
          title: Text('تقييم الطبيب', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
          centerTitle: true,
          backgroundColor: const Color(0xFF0047C3),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              // بطاقة الطبيب
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(.03), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: _p.withOpacity(0.1),
                      child: const Icon(Icons.person_rounded, size: 35, color: _p),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('كشف مكتمل', style: GoogleFonts.cairo(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold)),
                          Text(widget.doctorName, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // قسم اختيار النجوم
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text('كيف كانت تجربتك مع الطبيب؟', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        int starValue = index + 1;
                        return IconButton(
                          icon: Icon(
                            starValue <= _selectedStars ? Icons.star_rounded : Icons.star_border_rounded,
                            color: Colors.amber,
                            size: 42,
                          ),
                          onPressed: () => setState(() => _selectedStars = starValue),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // حقل كتابة التعليق
              Text('اكتب تعليقك ورأيك في الخدمة:', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              TextField(
                controller: _commentCtrl,
                maxLines: 5,
                style: GoogleFonts.cairo(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'شاركنا تفاصيل الكشف والمعاملة...',
                  hintStyle: GoogleFonts.cairo(color: Colors.grey[400], fontSize: 13),
                  fillColor: Colors.white,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _p, width: 1.5)),
                ),
              ),
              const SizedBox(height: 32),

              // زر الإرسال
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _p,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Text('إرسال التقييم والتعليق', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}