// lib/features/nurse/NurseAuthentication/nurse_forget_password_page.dart
//
// للربط من صفحة اللوجن (nurse_login_page.dart)، عدّل الـ onTap بتاع
// "هل نسيت كلمة السر ؟" ليكون:
//
//   onTap: () {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => const NurseForgetPasswordPage(),
//       ),
//     );
//   },
//
// ولا تنسى الـ import:
//   import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_forget_password_page.dart';
//
// صفحة "هل نسيت كلمة السر" - خطوتين:
// 1) إدخال البريد الإلكتروني -> إرسال OTP
// 2) إدخال الـ OTP + كلمة السر الجديدة -> تغيير كلمة السر
//
// مربوطة بـ:
//   POST /api/Authentication/ForgetPassswordViaOtp
//   PUT  /api/Authentication/ResetPasswordByOtp
// (الدالتين موجودتين في NurseApiService: forgetPasswordViaOtp / resetPasswordByOtp)

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_api_service.dart';

class NurseForgetPasswordPage extends StatefulWidget {
  const NurseForgetPasswordPage({super.key});

  @override
  State<NurseForgetPasswordPage> createState() =>
      _NurseForgetPasswordPageState();
}

class _NurseForgetPasswordPageState extends State<NurseForgetPasswordPage> {
  // ── Controllers ─────────────────────────────────
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  // ── State ───────────────────────────────────────
  // step 0 = إدخال الإيميل | step 1 = إدخال الـ OTP وكلمة السر الجديدة
  int _step = 0;

  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  static const Color _primaryColor = Color(0xFF0165FB);

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── الخطوة 1: إرسال الـ OTP ──────────────────────
  Future<void> _sendOtp() async {
    if (!_emailFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await NurseApiService.forgetPasswordViaOtp(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSnackBar(
          result['message'] ?? 'تم إرسال رمز التحقق إلى بريدك الإلكتروني',
          Colors.green,
        );
        setState(() => _step = 1);
      } else {
        _showSnackBar(result['message'] ?? 'فشل إرسال رمز التحقق', Colors.red);
      }
    } catch (e) {
      if (mounted) _showSnackBar('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── الخطوة 2: تغيير كلمة السر بالـ OTP ───────────
  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await NurseApiService.resetPasswordByOtp(
        email: _emailController.text.trim(),
        otp: _otpController.text.trim(),
        newPassword: _newPasswordController.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSnackBar(
          result['message'] ?? 'تم تغيير كلمة السر بنجاح',
          Colors.green,
        );
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          // الرجوع لصفحة تسجيل الدخول
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } else {
        _showSnackBar(
          result['message'] ?? 'فشل تغيير كلمة السر، تأكد من صحة الرمز',
          Colors.red,
        );
      }
    } catch (e) {
      if (mounted) _showSnackBar('حدث خطأ غير متوقع', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    setState(() => _isLoading = true);
    try {
      final result = await NurseApiService.forgetPasswordViaOtp(
        email: _emailController.text.trim(),
      );
      if (!mounted) return;
      _showSnackBar(
        result['success'] == true
            ? 'تم إعادة إرسال الرمز بنجاح'
            : (result['message'] ?? 'فشل إعادة إرسال الرمز'),
        result['success'] == true ? Colors.green : Colors.red,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: GoogleFonts.cairo()),
      backgroundColor: color,
      duration: const Duration(seconds: 3),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (_step == 1) {
              setState(() => _step = 0);
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),
              SizedBox(
                height: 80,
                width: 80,
                child: Image.asset('images/Red Simple Medical Health Logo.png'),
              ),
              const SizedBox(height: 20),
              Text(
                _step == 0 ? 'هل نسيت كلمة السر؟' : 'التحقق من الرمز',
                style: GoogleFonts.cairo(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Text(
                  _step == 0
                      ? 'أدخل بريدك الإلكتروني وسنرسل لك رمز تحقق (OTP) لإعادة تعيين كلمة السر'
                      : 'أدخل رمز التحقق الذي تم إرساله إلى\n${_emailController.text.trim()}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey.shade700),
                ),
              ),
              const SizedBox(height: 30),
              _step == 0 ? _buildEmailStep() : _buildResetStep(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ── UI: خطوة إدخال الإيميل ───────────────────────
  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        children: [
          _label('البريد الإلكتروني', right: 250),
          const SizedBox(height: 10),
          _inputField(
            controller: _emailController,
            hint: 'nurse@example.com',
            keyboard: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
                return 'البريد الإلكتروني غير صحيح';
              }
              return null;
            },
          ),
          const SizedBox(height: 30),
          _submitButton(
            label: 'إرسال رمز التحقق',
            onPressed: _isLoading ? null : _sendOtp,
          ),
        ],
      ),
    );
  }

  // ── UI: خطوة إدخال الـ OTP وكلمة السر الجديدة ────
  Widget _buildResetStep() {
    return Form(
      key: _resetFormKey,
      child: Column(
        children: [
          _label('رمز التحقق (OTP)', right: 260),
          const SizedBox(height: 10),
          _inputField(
            controller: _otpController,
            hint: '123456',
            keyboard: TextInputType.number,
            validator: (v) {
              if (v == null || v.isEmpty) return 'رمز التحقق مطلوب';
              return null;
            },
          ),
          const SizedBox(height: 15),
          _label('كلمة السر الجديدة', right: 230),
          const SizedBox(height: 10),
          _inputField(
            controller: _newPasswordController,
            hint: '•••••••••',
            obscure: !_isPasswordVisible,
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                color: Colors.grey,
              ),
              onPressed: () =>
                  setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'كلمة السر الجديدة مطلوبة';
              if (v.length < 6) return 'يجب أن تكون 6 أحرف على الأقل';
              return null;
            },
          ),
          const SizedBox(height: 15),
          _label('تأكيد كلمة السر', right: 240),
          const SizedBox(height: 10),
          _inputField(
            controller: _confirmPasswordController,
            hint: '•••••••••',
            obscure: !_isConfirmPasswordVisible,
            suffixIcon: IconButton(
              icon: Icon(
                _isConfirmPasswordVisible
                    ? Icons.visibility
                    : Icons.visibility_off,
                color: Colors.grey,
              ),
              onPressed: () => setState(
                  () => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'تأكيد كلمة السر مطلوب';
              if (v != _newPasswordController.text) {
                return 'كلمة السر غير متطابقة';
              }
              return null;
            },
          ),
          const SizedBox(height: 15),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: TextButton(
                onPressed: _isLoading ? null : _resendOtp,
                child: Text(
                  'إعادة إرسال الرمز',
                  style: GoogleFonts.cairo(
                    color: _primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          _submitButton(
            label: 'تغيير كلمة السر',
            onPressed: _isLoading ? null : _resetPassword,
          ),
        ],
      ),
    );
  }

  // ── Helper Widgets ──────────────────────────────
  Widget _label(String text, {required double right}) {
    return Container(
      padding: EdgeInsets.only(right: right),
      alignment: Alignment.centerRight,
      width: double.infinity,
      child: Text(
        text,
        style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled: true,
          fillColor: Colors.grey.shade100,
          suffixIcon: suffixIcon,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _primaryColor, width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.red, width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _submitButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return Center(
      child: SizedBox(
        height: 60,
        width: 380,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 2,
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 25,
                  width: 25,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
              : Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}