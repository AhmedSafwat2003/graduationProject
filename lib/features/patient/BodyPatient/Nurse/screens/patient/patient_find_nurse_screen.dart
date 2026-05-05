// lib/features/patient/BodyPatient/Nurse/screens/patient_find_nurse_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class PatientFindNurseScreen extends StatefulWidget {
  const PatientFindNurseScreen({super.key});

  @override
  State<PatientFindNurseScreen> createState() => _PatientFindNurseScreenState();
}

class _PatientFindNurseScreenState extends State<PatientFindNurseScreen>
    with AutomaticKeepAliveClientMixin {
  final _controller = TextEditingController();
  bool _isLoading = false;
  bool _success = false;
  String? _lastBookedId;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ✅ POST /api/Patient/book-nurse?NurseId=...
  Future<void> _book() async {
    final nurseId = _controller.text.trim();
    if (nurseId.isEmpty) {
      _snack('برجاء إدخال ID الممرض/ة', AppColors.error);
      return;
    }

    final confirmed = await _showConfirmDialog(nurseId);
    if (!confirmed) return;

    setState(() {
      _isLoading = true;
      _success = false;
    });

    try {
      final ok = await BookingApiService.bookNurse(nurseId);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _success = ok;
        if (ok) _lastBookedId = nurseId;
      });
      if (ok) {
        _controller.clear();
        _snack('تم إرسال طلب الحجز بنجاح ✓', AppColors.success);
      } else {
        _snack('فشل إرسال الطلب، تحقق من الـ ID', AppColors.error);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        // ✅ FIX: بدل '/login' route name
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      _snack(
          'حدث خطأ: ${msg.replaceAll('Exception: ', '')}', AppColors.error);
    }
  }

  Future<bool> _showConfirmDialog(String nurseId) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text('تأكيد الحجز',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ID الممرض/ة:\n$nurseId',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'هل تريد إرسال طلب الحجز لهذا الممرض/ة؟',
                  style: GoogleFonts.cairo(
                      fontSize: 13, color: AppColors.textGrey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.textGrey)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('تأكيد',
                    style: GoogleFonts.cairo(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'احجز بالـ ID',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.badge_rounded,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'احجز بـ ID الممرض/ة',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'أدخل ID الممرض/ة المباشر لإرسال طلب الحجز',
                    style: GoogleFonts.cairo(
                        color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Success Card
            if (_success && _lastBookedId != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: AppColors.success.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.success, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تم إرسال طلب الحجز بنجاح!',
                            style: GoogleFonts.cairo(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'انتظر تأكيد الممرض/ة من تبويب "حجوزاتي"',
                            style: GoogleFonts.cairo(
                              color: AppColors.success.withOpacity(0.8),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Form Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ID الممرض/ة',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _controller,
                    style: GoogleFonts.cairo(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'مثال: e5a19fe6-0e9b-4af2-a88c-...',
                      hintStyle: GoogleFonts.cairo(
                          color: AppColors.textGrey, fontSize: 12),
                      prefixIcon: const Icon(Icons.person_search_rounded,
                          color: AppColors.primary),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.paste_rounded,
                            color: AppColors.textGrey, size: 20),
                        tooltip: 'لصق من الحافظة',
                        onPressed: () async {
                          final data =
                              await Clipboard.getData('text/plain');
                          if (data?.text != null) {
                            _controller.text = data!.text!.trim();
                          }
                        },
                      ),
                      filled: true,
                      fillColor: AppColors.bg,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Book Button
                  GestureDetector(
                    onTap: _isLoading ? null : _book,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: _isLoading
                            ? null
                            : const LinearGradient(
                                colors: [AppColors.primary, AppColors.accent],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                        color:
                            _isLoading ? AppColors.divider : null,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _isLoading
                            ? []
                            : [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: Center(
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.send_rounded,
                                      color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'إرسال طلب الحجز',
                                    style: GoogleFonts.cairo(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_rounded,
                            color: AppColors.primary, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ستجد ID الممرض/ة في بروفايله داخل التطبيق.\nبعد إرسال الطلب، سيقوم الممرض/ة بتأكيد الحجز.',
                            style: GoogleFonts.cairo(
                              color: AppColors.primary,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}