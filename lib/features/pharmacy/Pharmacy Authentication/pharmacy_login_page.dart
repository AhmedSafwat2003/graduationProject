// lib/features/pharmacy/PharmacyAuthentication/pharmacy_login_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_dashboard_page.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_main_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_forget_password_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_register_page.dart';
class PharmacyLoginPage extends StatefulWidget {
  const PharmacyLoginPage({super.key});

  @override
  State<PharmacyLoginPage> createState() => _PharmacyLoginPageState();
}

class _PharmacyLoginPageState extends State<PharmacyLoginPage> {
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey            = GlobalKey<FormState>();

  bool _isPasswordVisible = false;
  bool _isLoading         = false;
  bool _rememberMe        = false; // ✅ تذكرني

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials(); // ✅ تحميل البيانات المحفوظة عند فتح الصفحة
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // ✅ تحميل الإيميل والباسورد المحفوظين
  // ─────────────────────────────────────────────
  Future<void> _loadSavedCredentials() async {
    final saved = await PharmacyAuthenticationApiService.getSavedCredentials();
    if (saved['email'] != null && saved['password'] != null) {
      setState(() {
        _emailController.text    = saved['email']!;
        _passwordController.text = saved['password']!;
        _rememberMe              = true;
      });
    }
  }

  // ─────────────────────────────────────────────
  // ✅ تسجيل الدخول مع حفظ البيانات
  // ─────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await PharmacyAuthenticationApiService.login(
        email:        _emailController.text.trim(),
        password:     _passwordController.text,
        allowedRoles: const ['pharmacy'],
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => {
          'success': false,
          'message': 'انتهت مهلة الاتصال. تحقق من الاتصال بالإنترنت.',
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        // ✅ حفظ أو مسح البيانات بناءً على خيار "تذكرني"
        if (_rememberMe) {
          await PharmacyAuthenticationApiService.saveCredentials(
            email:    _emailController.text.trim(),
            password: _passwordController.text,
          );
        } else {
          await PharmacyAuthenticationApiService.clearCredentials();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'تم تسجيل الدخول بنجاح',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 1),
          ),
        );

        // ✅ التعديل الجديد: جلب الـ ID من البروفايل بدلاً من الـ Login Result
        try {
          // نجلب بيانات الصيدلية من السيرفر لأنها تحتوي على الـ ID
          final profile = await PharmacyApiService.getProfile();
          String pId = profile.id; // الآن حصلنا على الـ ID بشكل صحيح 100%

// بعد تسجيل الدخول ناجح:
Navigator.pushReplacement(
  context,
  MaterialPageRoute(
    builder: (_) => PharmacyMainPage(
      currentUserId: 'الـ ID الخاص بالمستخدم من SharedPreferences أو الـ Token',pharmacyId: profile.id
    ),
  ),
); 
        } catch (e) {
          print("❌ فشل في جلب البروفايل: $e");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم تسجيل الدخول لكن فشل جلب بيانات الصيدلية',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'فشل تسجيل الدخول',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('❌ Login Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ في تسجيل الدخول',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────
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

                // ✅ Logo
                SizedBox(
                  height: 100,
                  width:  100,
                  child:  Image.asset(
                    "images/Red Simple Medical Health Logo.png",
                  ),
                ),

                const SizedBox(height: 20),

                // ✅ عنوان الصفحة
                Container(
                  padding: const EdgeInsets.only(right: 20),
                  height:  80,
                  child: Text(
                    "تسجيل دخول الصيدلية",
                    style: GoogleFonts.cairo(
                      fontSize:   26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // ── Label: البريد الإلكتروني
                Container(
                  padding: const EdgeInsets.only(right: 270),
                  child: Text(
                    "البريد الإلكتروني",
                    style: GoogleFonts.cairo(
                      fontSize:   15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // ── Email Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller:    _emailController,
                    keyboardType:  TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(v))
                        return 'البريد الإلكتروني غير صحيح';
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText:  "pharmacy@example.com",
                      hintStyle: GoogleFonts.cairo(
                        color: Colors.grey, fontSize: 18,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20,
                      ),
                      filled:    true,
                      fillColor: Colors.grey.shade100,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF0165FB), width: 1.4,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1.4),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Label: كلمة السر
                Container(
                  padding: const EdgeInsets.only(right: 290),
                  child: Text(
                    "كلمة السر",
                    style: GoogleFonts.cairo(
                      fontSize:   15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // ── Password Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: TextFormField(
                    controller:  _passwordController,
                    obscureText: !_isPasswordVisible,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                      if (v.length < 6)
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText:  "•••••••••",
                      hintStyle: GoogleFonts.cairo(
                        color: Colors.grey, fontSize: 15,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20,
                      ),
                      filled:    true,
                      fillColor: Colors.grey.shade100,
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
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF0165FB), width: 1.4,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 1.4),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ✅ Row: تذكرني + نسيت كلمة السر
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // ── نسيت كلمة السر (يسار)
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const PharmacyForgotPasswordPage(),
                            ),
                          );
                        },
                        child: Text(
                          "هل نسيت كلمة السر ؟",
                          style: GoogleFonts.cairo(
                            fontSize:   15,
                            fontWeight: FontWeight.w600,
                            color:      const Color(0xFF0165FB),
                          ),
                        ),
                      ),

                      // ── تذكرني (يمين)
                      Row(
                        children: [
                          Text(
                            "تذكرني",
                            style: GoogleFonts.cairo(
                              fontSize:   14,
                              fontWeight: FontWeight.w600,
                              color:      Colors.black87,
                            ),
                          ),
                          Transform.scale(
                            scale: 0.9,
                            child: Checkbox(
                              value:          _rememberMe,
                              activeColor:    const Color(0xFF0165FB),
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

                // ✅ زر تسجيل الدخول
                Center(
                  child: SizedBox(
                    height: 60,
                    width:  380,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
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
                              width:  25,
                              child:  CircularProgressIndicator(
                                color:       Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : Text(
                              "تسجيل الدخول",
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize:   21,
                                fontWeight: FontWeight.bold,
                                color:      Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // ✅ إنشاء حساب جديد
                Padding(
                  padding: const EdgeInsets.only(left: 98),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PharmacyRegisterPage(),
                            ),
                          );
                        },
                        child: Text(
                          "إنشاء حساب",
                          style: GoogleFonts.cairo(
                            fontSize:   16,
                            fontWeight: FontWeight.bold,
                            color:      Colors.green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        "صيدلية جديدة ؟",
                        style: GoogleFonts.cairo(
                          fontSize:   16,
                          fontWeight: FontWeight.w600,
                          color:      Colors.black87,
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
}