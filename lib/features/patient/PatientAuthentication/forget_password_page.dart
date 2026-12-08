// lib/features/patient/PatientAuthentication/forget_password_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';

// ══════════════════════════════════════════════════════════════════
//  STEP 1 – إدخال الإيميل وإرسال رابط الريست
// ══════════════════════════════════════════════════════════════════
class ForgetPasswordPage extends StatefulWidget {
  const ForgetPasswordPage({super.key});

  @override
  State<ForgetPasswordPage> createState() => _ForgetPasswordPageState();
}

class _ForgetPasswordPageState extends State<ForgetPasswordPage> {
  final _emailCtrl = TextEditingController();
  final _formKey   = GlobalKey<FormState>();
  bool _loading    = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final result = await LoginPatientApiService.forgetPassword(
        email: _emailCtrl.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _snack(result['message'] ?? 'تم إرسال رابط إعادة التعيين إلى بريدك', Colors.green);

        // ننتقل لصفحة إعادة تعيين كلمة السر
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResetPasswordPage(email: _emailCtrl.text.trim()),
          ),
        );
      } else {
        _snack(result['message'] ?? 'فشل الإرسال، تحقق من البريد الإلكتروني', Colors.red);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      duration:        const Duration(seconds: 4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation:        0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                // أيقونة
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0165FB).withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_reset_rounded,
                    size: 54,
                    color: Color(0xFF0165FB),
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'نسيت كلمة السر؟',
                  style: GoogleFonts.cairo(
                    fontSize: 26, fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),

                Text(
                  'أدخل بريدك الإلكتروني وسنرسل لك رابطاً\nلإعادة تعيين كلمة السر',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    color: Colors.grey.shade600,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 40),

                // حقل الإيميل
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'البريد الإلكتروني',
                    style: GoogleFonts.cairo(
                      fontSize: 15, fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller:  _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'example@gmail.com',
                    hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
                    prefixIcon: const Icon(Icons.email_outlined, color: Colors.grey),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 18),
                    filled:    true,
                    fillColor: Colors.grey.shade100,
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF0165FB), width: 1.4)),
                    errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.red)),
                    focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1.4)),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'البريد الإلكتروني مطلوب';
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(v.trim())) {
                      return 'البريد الإلكتروني غير صحيح';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 36),

                // زر الإرسال
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _send,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0165FB),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 25, height: 25,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 3))
                        : Text(
                            'إرسال رابط إعادة التعيين',
                            style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // رابط الرجوع لتسجيل الدخول
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'تذكرت كلمة السر؟ ',
                      style: GoogleFonts.cairo(
                          fontSize: 15, color: Colors.black87),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text(
                        'تسجيل الدخول',
                        style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0165FB),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
//  STEP 2 – إدخال userId + token + كلمة السر الجديدة
//  (المستخدم يحصل على البيانات دي من الإيميل اللي وصله)
// ══════════════════════════════════════════════════════════════════
class ResetPasswordPage extends StatefulWidget {
  final String email;
  const ResetPasswordPage({super.key, required this.email});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _userIdCtrl  = TextEditingController();
  final _tokenCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _formKey     = GlobalKey<FormState>();

  bool _loading      = false;
  bool _showPass     = false;

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _tokenCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final result = await LoginPatientApiService.resetPassword(
        userId:      _userIdCtrl.text.trim(),
        token:       _tokenCtrl.text.trim(),
        newPassword: _passCtrl.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _snack(result['message'] ?? 'تم إعادة تعيين كلمة السر بنجاح', Colors.green);
        // رجوع لصفحة تسجيل الدخول
        Navigator.popUntil(context, (route) => route.isFirst);
      } else {
        _snack(result['message'] ?? 'فشل إعادة التعيين', Colors.red);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      duration:        const Duration(seconds: 4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation:        0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0165FB).withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_open_rounded,
                    size: 54,
                    color: Color(0xFF0165FB),
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'إعادة تعيين كلمة السر',
                  style: GoogleFonts.cairo(
                    fontSize: 24, fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),

                // بانر توضيحي
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0165FB).withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF0165FB).withOpacity(0.2)),
                  ),
                  child: Text(
                    'تم إرسال رسالة إلى بريدك الإلكتروني تحتوي على\n'
                    'UserId و Token، استخدمهما أدناه مع كلمة السر الجديدة.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: const Color(0xFF0165FB),
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // User ID
                _label('User ID'),
                const SizedBox(height: 8),
                _field(
                  ctrl:    _userIdCtrl,
                  hint:    'e.g. 65eafbe1-0402-456d-b24a-...',
                  icon:    Icons.person_pin_outlined,
                  ltr:     true,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'User ID مطلوب' : null,
                ),
                const SizedBox(height: 18),

                // Token
                _label('Token'),
                const SizedBox(height: 8),
                _field(
                  ctrl:    _tokenCtrl,
                  hint:    'الرمز المرسل في الإيميل',
                  icon:    Icons.key_outlined,
                  ltr:     true,
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Token مطلوب' : null,
                ),
                const SizedBox(height: 18),

                // كلمة السر الجديدة
                _label('كلمة السر الجديدة'),
                const SizedBox(height: 8),
                TextFormField(
                  controller:  _passCtrl,
                  obscureText: !_showPass,
                  decoration: InputDecoration(
                    hintText:  '••••••••••',
                    hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
                    prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPass ? Icons.visibility : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () => setState(() => _showPass = !_showPass),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 18),
                    filled:    true,
                    fillColor: Colors.grey.shade100,
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF0165FB), width: 1.4)),
                    errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.red)),
                    focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1.4)),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                    if (v.length < 8) return 'يجب أن تكون 8 أحرف على الأقل';
                    if (!RegExp(r'^(?=.*[A-Z])(?=.*[0-9])').hasMatch(v)) {
                      return 'يجب أن تحتوي على حرف كبير ورقم على الأقل';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 36),

                // زر التأكيد
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _reset,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0165FB),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 25, height: 25,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 3))
                        : Text(
                            'تأكيد إعادة التعيين',
                            style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Align(
        alignment: Alignment.centerRight,
        child: Text(text,
            style: GoogleFonts.cairo(
                fontSize: 15, fontWeight: FontWeight.bold)),
      );

  Widget _field({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    bool ltr         = false,
    int maxLines     = 1,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller:    ctrl,
        maxLines:      maxLines,
        textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
        decoration: InputDecoration(
          hintText:  hint,
          hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.grey),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          filled:    true,
          fillColor: Colors.grey.shade100,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF0165FB), width: 1.4)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.4)),
        ),
        validator: validator,
      );
}