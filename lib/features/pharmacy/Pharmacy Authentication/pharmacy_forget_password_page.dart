// lib/features/pharmacy/PharmacyAuthentication/pharmacy_forgot_password_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';

class PharmacyForgotPasswordPage extends StatefulWidget {
  const PharmacyForgotPasswordPage({super.key});

  @override
  State<PharmacyForgotPasswordPage> createState() =>
      _PharmacyForgotPasswordPageState();
}

class _PharmacyForgotPasswordPageState
    extends State<PharmacyForgotPasswordPage> {
  // ── Step 1: Email
  final _emailController = TextEditingController();
  final _emailFormKey    = GlobalKey<FormState>();

  // ── Step 2: OTP + New Password
  final _otpController         = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _resetFormKey          = GlobalKey<FormState>();

  bool _isLoading            = false;
  bool _otpSent              = false; // false = Step 1 | true = Step 2
  bool _newPasswordVisible   = false;
  bool _confirmPasswordVisible = false;

  // البريد المرسل إليه الـ OTP (نحتاجه في Step 2)
  String _sentToEmail = '';

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // Step 1: إرسال OTP للإيميل
  // ─────────────────────────────────────────────
  Future<void> _sendOtp() async {
    if (!_emailFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await PharmacyAuthenticationApiService.forgetPasswordSendOtp(
        email: _emailController.text.trim(),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => {
          'success': false,
          'message': 'انتهت مهلة الاتصال. تحقق من الإنترنت.',
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _sentToEmail = _emailController.text.trim();
        setState(() => _otpSent = true);
        _showSnackBar(
          'تم إرسال كود التحقق إلى $_sentToEmail',
          Colors.green,
        );
      } else {
        _showSnackBar(result['message'] ?? 'حدث خطأ', Colors.red);
      }
    } catch (e) {
      if (mounted) _showSnackBar('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─────────────────────────────────────────────
  // Step 2: تغيير كلمة السر بالـ OTP
  // ─────────────────────────────────────────────
  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await PharmacyAuthenticationApiService.resetPasswordByOtp(
        email:       _sentToEmail,
        otp:         _otpController.text.trim(),
        newPassword: _newPasswordController.text,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => {
          'success': false,
          'message': 'انتهت مهلة الاتصال. تحقق من الإنترنت.',
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSnackBar('تم تغيير كلمة السر بنجاح ✅', Colors.green);
        // ✅ رجوع لصفحة تسجيل الدخول بعد ثانية
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) Navigator.of(context).pop();
      } else {
        _showSnackBar(result['message'] ?? 'حدث خطأ', Colors.red);
      }
    } catch (e) {
      if (mounted) _showSnackBar('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // UI helpers
  // ─────────────────────────────────────────────
  InputDecoration _inputDecoration({
    required String hint,
    Widget? suffix,
    Widget? prefix,
  }) {
    return InputDecoration(
      hintText:        hint,
      hintStyle:       GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
      contentPadding:  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      filled:          true,
      fillColor:       Colors.grey.shade100,
      suffixIcon:      suffix,
      prefixIcon:      prefix,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: Color(0xFF0165FB), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: Colors.red, width: 1.4),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor:  Colors.white,
        elevation:        0,
        centerTitle:      true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () {
            if (_otpSent) {
              // رجوع للـ Step 1 بدل إغلاق الصفحة
              setState(() {
                _otpSent = false;
                _otpController.clear();
                _newPasswordController.clear();
                _confirmPasswordController.clear();
              });
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          'استعادة كلمة السر',
          style: GoogleFonts.cairo(
            fontSize:   20,
            fontWeight: FontWeight.w700,
            color:      Colors.black87,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: _otpSent ? _buildStep2() : _buildStep1(),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Step 1 Widget: إدخال البريد الإلكتروني
  // ─────────────────────────────────────────────
  Widget _buildStep1() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(height: 30),

          // أيقونة مظروف
          Center(
            child: Container(
              width:  90,
              height: 90,
              decoration: BoxDecoration(
                color:        const Color(0xFF0165FB).withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                size:  50,
                color: Color(0xFF0165FB),
              ),
            ),
          ),

          const SizedBox(height: 24),

          Center(
            child: Text(
              'نسيت كلمة السر؟',
              style: GoogleFonts.cairo(
                fontSize:   22,
                fontWeight: FontWeight.w700,
                color:      Colors.black87,
              ),
            ),
          ),

          const SizedBox(height: 8),

          Center(
            child: Text(
              'أدخل البريد الإلكتروني المسجل وسنرسل لك كود التحقق',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 14,
                color:    Colors.grey.shade600,
              ),
            ),
          ),

          const SizedBox(height: 35),

          // Label
          Text(
            'البريد الإلكتروني',
            style: GoogleFonts.cairo(
              fontSize:   15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          // Email Field
          TextFormField(
            controller:   _emailController,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            validator: (v) {
              if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                return 'البريد الإلكتروني غير صحيح';
              return null;
            },
            decoration: _inputDecoration(
              hint:   'pharmacy@example.com',
              prefix: const Icon(Icons.email_outlined, color: Colors.grey),
            ),
          ),

          const SizedBox(height: 35),

          // زر الإرسال
          SizedBox(
            width:  double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _sendOtp,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0165FB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 2,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 24,
                      width:  24,
                      child:  CircularProgressIndicator(
                        color:       Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  : Text(
                      'إرسال كود التحقق',
                      style: GoogleFonts.cairo(
                        fontSize:   18,
                        fontWeight: FontWeight.bold,
                        color:      Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Step 2 Widget: إدخال OTP + كلمة السر الجديدة
  // ─────────────────────────────────────────────
  Widget _buildStep2() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(height: 20),

          Center(
            child: Container(
              width:  90,
              height: 90,
              decoration: BoxDecoration(
                color:        Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.verified_outlined,
                size:  50,
                color: Colors.green,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              'تم إرسال الكود!',
              style: GoogleFonts.cairo(
                fontSize:   22,
                fontWeight: FontWeight.w700,
                color:      Colors.black87,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Center(
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey.shade600),
                children: [
                  const TextSpan(text: 'تم إرسال الكود إلى\n'),
                  TextSpan(
                    text:  _sentToEmail,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      color:      const Color(0xFF0165FB),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          // ── كود التحقق
          Text(
            'كود التحقق (OTP)',
            style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          TextFormField(
            controller:   _otpController,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign:    TextAlign.center,
            maxLength:    6,
            style: GoogleFonts.cairo(
              fontSize:      22,
              fontWeight:    FontWeight.bold,
              letterSpacing: 10,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'كود التحقق مطلوب';
              if (v.length < 4) return 'الكود غير صحيح';
              return null;
            },
            decoration: _inputDecoration(
              hint: '------',
            ).copyWith(
              counterText: '',
              hintStyle: GoogleFonts.cairo(
                color:         Colors.grey,
                fontSize:      22,
                letterSpacing: 10,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── كلمة السر الجديدة
          Text(
            'كلمة السر الجديدة',
            style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          TextFormField(
            controller:  _newPasswordController,
            obscureText: !_newPasswordVisible,
            validator: (v) {
              if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
              if (v.length < 6) return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
              return null;
            },
            decoration: _inputDecoration(
              hint: '•••••••••',
              suffix: IconButton(
                icon: Icon(
                  _newPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  color: Colors.grey,
                ),
                onPressed: () =>
                    setState(() => _newPasswordVisible = !_newPasswordVisible),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── تأكيد كلمة السر
          Text(
            'تأكيد كلمة السر',
            style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          TextFormField(
            controller:  _confirmPasswordController,
            obscureText: !_confirmPasswordVisible,
            validator: (v) {
              if (v == null || v.isEmpty) return 'تأكيد كلمة السر مطلوب';
              if (v != _newPasswordController.text)
                return 'كلمتا السر غير متطابقتين';
              return null;
            },
            decoration: _inputDecoration(
              hint: '•••••••••',
              suffix: IconButton(
                icon: Icon(
                  _confirmPasswordVisible
                      ? Icons.visibility
                      : Icons.visibility_off,
                  color: Colors.grey,
                ),
                onPressed: () => setState(
                    () => _confirmPasswordVisible = !_confirmPasswordVisible),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // إعادة إرسال الكود
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() => _otpSent = false);
                    },
              child: Text(
                'إعادة إرسال الكود؟',
                style: GoogleFonts.cairo(
                  color:      const Color(0xFF0165FB),
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // زر تغيير كلمة السر
          SizedBox(
            width:  double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _resetPassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0165FB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 2,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 24,
                      width:  24,
                      child:  CircularProgressIndicator(
                        color:       Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  : Text(
                      'تغيير كلمة السر',
                      style: GoogleFonts.cairo(
                        fontSize:   18,
                        fontWeight: FontWeight.bold,
                        color:      Colors.white,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}