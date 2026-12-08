import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_api_service.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_forget_password_page.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_register_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/nurse_dashboard_screen.dart';

class NurseLoginPage extends StatefulWidget {
  const NurseLoginPage({super.key});
  @override
  State<NurseLoginPage> createState() => _NurseLoginPageState();
}
class _NurseLoginPageState extends State<NurseLoginPage> {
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
  _loadSavedCredentials();
}

Future<void> _loadSavedCredentials() async {
  final saved = await NurseApiService.getSavedCredentials();
  if (saved['email'] != null && saved['password'] != null) {
    setState(() {
      _emailController.text    = saved['email']!;
      _passwordController.text = saved['password']!;
      _rememberMe              = true;
    });
  }
}
  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      try {
        final result = await NurseApiService.login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ).timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            return {
              'success': false,
              'message': 'انتهت مهلة الاتصال. تحقق من الاتصال بالإنترنت.',
            };
          },
        );
        if (!mounted) return;
        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'],
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 1),
            ),
          );

          if (_rememberMe) {
  await NurseApiService.saveCredentials(
    email:    _emailController.text.trim(),
    password: _passwordController.text,
  );
} else {
  await NurseApiService.clearCredentials();
}
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const NurseDashboardScreen(),
            ),
            (route) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'],
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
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
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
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
                SizedBox(
                  height: 100,
                  width: 100,
                  child: Image.asset("images/Red Simple Medical Health Logo.png"),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.only(right: 20),
                  height: 80,
                  child: Text(
                    "تسجيل الدخول",
                    style: GoogleFonts.cairo(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.only(right: 270),
                  child: Text(
                    "البريد الالكتروني",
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'البريد الإلكتروني مطلوب';
                      }
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(value)) {
                        return 'البريد الإلكتروني غير صحيح';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "nurse@example.com",
                      hintStyle:
                          GoogleFonts.cairo(color: Colors.grey, fontSize: 18),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 20),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF0165FB), width: 1.4),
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
                Container(
                  padding: const EdgeInsets.only(right: 290),
                  child: Text(
                    "كلمة السر",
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'كلمة السر مطلوبة';
                      }
                      if (value.length < 6) {
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "•••••••••",
                      hintStyle:
                          GoogleFonts.cairo(color: Colors.grey, fontSize: 15),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 20),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            _isPasswordVisible = !_isPasswordVisible;
                          });
                        },
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF0165FB), width: 1.4),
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
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NurseForgetPasswordPage(),
                      ),
                    );
                  },
                  child: // ✅ وحط ده بدله
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 15),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const NurseForgetPasswordPage(),
          ),
        ),
        child: Text(
          'هل نسيت كلمة السر ؟',
          style: GoogleFonts.cairo(
            fontSize: 15, fontWeight: FontWeight.w600,
            color: const Color(0xFF0165FB),
          ),
        ),
      ),
      Row(
        children: [
          Text(
            'تذكرني',
            style: GoogleFonts.cairo(
              fontSize: 14, fontWeight: FontWeight.w600,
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
              onChanged: (v) => setState(() => _rememberMe = v ?? false),
            ),
          ),
        ],
      ),
    ],
  ),
),),
                const SizedBox(height: 25),
                Center(
                  child: SizedBox(
                    height: 60,
                    width: 380,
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
                              width: 25,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : Text(
                              "تسجيل الدخول",
                              textAlign: TextAlign.center,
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
                Padding(
                  padding: const EdgeInsets.only(left: 98),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NurseRegisterPage(),
                            ),
                          );
                        },
                        child: Text(
                          "انشاء حساب",
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        "مستخدم جديد ؟",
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
}