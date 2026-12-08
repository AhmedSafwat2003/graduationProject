// lib/features/doctor/doctor_login_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/doctor_api_service.dart';
import 'package:graduation_project/features/doctor/doctor_home.dart';
import 'package:graduation_project/features/doctor/doctor_register_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/forget_password_page.dart';

class DoctorLoginPage extends StatefulWidget {
  const DoctorLoginPage({super.key});

  @override
  State<DoctorLoginPage> createState() => _DoctorLoginPageState();
}

class _DoctorLoginPageState extends State<DoctorLoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  bool _rememberMe = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials(); // ✅ أضف السطر ده
  }

  Future<void> _loadSavedCredentials() async {
    final saved = await DoctorApiService.getSavedCredentials();
    if (saved['email'] != null && saved['password'] != null) {
      setState(() {
        _emailController.text = saved['email']!;
        _passwordController.text = saved['password']!;
        _rememberMe = true;
      });
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result =
          await MedixApiService.login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ).timeout(
            const Duration(seconds: 10),
            onTimeout: () => {
              'success': false,
              'message': 'انتهت مهلة الاتصال. تحقق من الاتصال بالإنترنت.',
            },
          );

      if (!mounted) return;

      if (result['success'] == true) {
        final role = result['role']?.toString().toLowerCase() ?? '';

        // ✅ تحقق إن الحساب دكتور فعلاً
        if (role != 'doctor') {
          await MedixApiService.logout();
          _snack('هذا الحساب ليس حساب دكتور', Colors.red);
          return;
        }
        if (_rememberMe) {
          await DoctorApiService.saveCredentials(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
        } else {
          await DoctorApiService.clearCredentials();
        }
        // ✅ دكتور — روح على الصفحة الصح
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DoctorHomeScreen()),
        );
      } else {
        _snack(result['message'] ?? 'فشل تسجيل الدخول', Colors.red);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ: ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 60),

                SizedBox(
                  height: 100,
                  width: 100,
                  child: Image.asset(
                    'images/Red Simple Medical Health Logo.png',
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.only(right: 20),
                  height: 80,
                  child: Text(
                    'تسجيل الدخول',
                    style: GoogleFonts.cairo(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // ── البريد الإلكتروني ───────────────────────
                Container(
                  padding: const EdgeInsets.only(right: 270),
                  child: Text(
                    'البريد الالكتروني',
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.isEmpty)
                        return 'البريد الإلكتروني مطلوب';
                      if (!RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      ).hasMatch(v))
                        return 'البريد الإلكتروني غير صحيح';
                      return null;
                    },
                    decoration: _inputDecoration('doctor@gmail.com'),
                  ),
                ),
                const SizedBox(height: 20),

                // ── كلمة السر ───────────────────────────────
                Container(
                  padding: const EdgeInsets.only(right: 290),
                  child: Text(
                    'كلمة السر',
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller: _passwordController,
                    obscureText: !_isPasswordVisible,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                      if (v.length < 6)
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      return null;
                    },
                    decoration: _inputDecoration('•••••••••').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey,
                        ),
                        onPressed: () => setState(
                          () => _isPasswordVisible = !_isPasswordVisible,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── نسيت كلمة السر ──────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // نسيت كلمة السر (يسار)
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ForgetPasswordPage(),
                          ),
                        ),
                        child: Text(
                          'هل نسيت كلمة السر ؟',
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0165FB),
                          ),
                        ),
                      ),
                      // تذكرني (يمين)
                      Row(
                        children: [
                          Text(
                            'تذكرني',
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Transform.scale(
                            scale: 0.9,
                            child: Checkbox(
                              value: _rememberMe,
                              activeColor: const Color(0xFF0165FB),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (v) =>
                                  setState(() => _rememberMe = v ?? false),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),

                // ── زر تسجيل الدخول ─────────────────────────
                Center(
                  child: SizedBox(
                    height: 60,
                    width: 380,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0165FB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                              'تسجيل الدخول',
                              style: GoogleFonts.cairo(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                // ── إنشاء حساب ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(left: 98),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DoctorRegisterPage(),
                          ),
                        ),
                        child: Text(
                          'انشاء حساب',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'مستخدم جديد ؟',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper: InputDecoration مشتركة ───────────────────────
  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 18),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
    filled: true,
    fillColor: Colors.grey.shade100,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFF0165FB), width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.red, width: 1.4),
    ),
  );
}
