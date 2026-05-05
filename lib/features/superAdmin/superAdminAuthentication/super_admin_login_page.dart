// lib/features/super_admin/Super Admin Authentication/super_admin_login_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_api_service.dart';
import 'package:graduation_project/features/superAdmin/super_admin_home_page.dart';
//import 'package:graduation_project/features/super_admin/dashboard/super_admin_home_page.dart';

class SuperAdminLoginPage extends StatefulWidget {
  const SuperAdminLoginPage({super.key});

  @override
  State<SuperAdminLoginPage> createState() => _SuperAdminLoginPageState();
}

class _SuperAdminLoginPageState extends State<SuperAdminLoginPage> {
  final TextEditingController _emailController    = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _isPasswordVisible = false;
  bool _isLoading         = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final result = await SuperAdminApiService.login(
          email:        _emailController.text.trim(),
          password:     _passwordController.text,
          allowedRoles: const ['superadmin'],
        ).timeout(
          const Duration(seconds: 10),
          onTimeout: () => {
            'success': false,
            'message': 'انتهت مهلة الاتصال. تحقق من الاتصال بالإنترنت.',
          },
        );

        if (!mounted) return;

        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'], style: GoogleFonts.cairo()),
              backgroundColor: const Color(0xFF7C3AED),
              duration: const Duration(seconds: 1),
            ),
          );
         Navigator.pushAndRemoveUntil(
           context,
           MaterialPageRoute(
               builder: (_) => const SuperAdminHomePage()),
           (route) => false,
         );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'], style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        print('❌ SuperAdmin Login Error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('حدث خطأ في تسجيل الدخول',
                  style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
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

                // ── Logo with SuperAdmin badge ──
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    SizedBox(
                      height: 100,
                      width: 100,
                      child: Image.asset(
                          "images/Red Simple Medical Health Logo.png"),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'SA',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ── Title ──
                Container(
                  padding: const EdgeInsets.only(right: 20),
                  height: 80,
                  child: Text(
                    "تسجيل دخول السوبر أدمن",
                    style: GoogleFonts.cairo(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                // ── Role chip ──
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: const Color(0xFF7C3AED).withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shield_rounded,
                          size: 16, color: Color(0xFF7C3AED)),
                      const SizedBox(width: 6),
                      Text(
                        'Super Admin Access',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: const Color(0xFF7C3AED),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // ── Email ──
                Container(
                  padding: const EdgeInsets.only(right: 270),
                  child: Text(
                    "البريد الإلكتروني",
                    style: GoogleFonts.cairo(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 14),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'البريد الإلكتروني مطلوب';
                     if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(value))
                     return 'البريد الإلكتروني غير صحيح';
                      return null;
                    },
                    decoration: _inputDecoration(
                        hint: "superadmin@medix.com",
                        focusColor: const Color(0xFF7C3AED)),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Password ──
                Container(
                  padding: const EdgeInsets.only(right: 290),
                  child: Text(
                    "كلمة السر",
                    style: GoogleFonts.cairo(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 14),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller: _passwordController,
                    obscureText: !_isPasswordVisible,
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'كلمة السر مطلوبة';
                      if (value.length < 6)
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      return null;
                    },
                    decoration: _inputDecoration(
                      hint: "•••••••••",
                      focusColor: const Color(0xFF7C3AED),
                      suffix: IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey,
                        ),
                        onPressed: () => setState(
                            () => _isPasswordVisible = !_isPasswordVisible),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                // ── Login button ──
                Center(
                  child: SizedBox(
                    height: 60,
                    width: 380,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 25,
                              width: 25,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 3),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.shield_rounded,
                                    color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  "تسجيل الدخول",
                                  style: GoogleFonts.cairo(
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required Color focusColor,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText:       hint,
        hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 15),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 20, vertical: 20),
        filled:      true,
        fillColor:   Colors.grey.shade100,
        suffixIcon:  suffix,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: focusColor, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.4),
        ),
      );
}