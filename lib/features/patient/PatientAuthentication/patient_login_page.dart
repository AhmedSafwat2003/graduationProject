// lib/features/patient/patient_login_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
import 'package:graduation_project/features/patient/BottomPages/bottom_navigation_bar_page.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/patient_register_page.dart';
 import 'package:graduation_project/features/patient/PatientAuthentication/forget_password_page.dart';

class PatientLoginPage extends StatefulWidget {
  const PatientLoginPage({super.key});
  @override
  State<PatientLoginPage> createState() => _PatientLoginPageState();
}

class _PatientLoginPageState extends State<PatientLoginPage> {
  final _email    = TextEditingController();
  final _password = TextEditingController();
  final _formKey  = GlobalKey<FormState>();

  bool _showPass = false;
  bool _loading  = false;
  bool _rememberMe = false; 

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
void initState() {
  super.initState();
  _loadSavedCredentials(); // ✅ أضف السطر ده
}

Future<void> _loadSavedCredentials() async {
  final saved = await LoginPatientApiService.getSavedCredentials();
  if (saved['email'] != null && saved['password'] != null) {
    setState(() {
      _email.text    = saved['email']!;
      _password.text = saved['password']!;
      _rememberMe    = true;
    });
  }
}

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final result = await MedixApiService.login(
        email:    _email.text.trim(),
        password: _password.text,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => {'success': false, 'message': 'انتهت مهلة الاتصال'},
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final role = result['role']?.toString().toLowerCase() ?? '';
        // ✅ تحقق إن الحساب مريض فعلاً
        if (role != 'patient') {
          await MedixApiService.logout();
          _snack('هذا الحساب ليس حساب مريض', Colors.red);
          return;
        }
if (_rememberMe) {
  await LoginPatientApiService.saveCredentials(
    email:    _email.text.trim(),
    password: _password.text,
  );
} else {
  await LoginPatientApiService.clearCredentials();
}
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const BottomNavigationBarPage()));
      } else {
        _snack(result['message'] ?? 'فشل تسجيل الدخول', Colors.red);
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
      duration:        const Duration(seconds: 3),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(children: [
              const SizedBox(height: 60),
              SizedBox(height: 100, width: 100,
                  child: Image.asset('images/Red Simple Medical Health Logo.png')),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.only(right: 20),
                height: 80,
                child: Text('تسجيل الدخول',
                    style: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 30),

              _rightLabel('البريد الالكتروني', 270),
              const SizedBox(height: 14),
              _field(
                controller:  _email,
                hint:        'example@gmail.com',
                keyboard:    TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                    return 'البريد الإلكتروني غير صحيح';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              _rightLabel('كلمة السر', 290),
              const SizedBox(height: 14),
              _field(
                controller: _password,
                hint:       '•••••••••',
                obscure:    !_showPass,
                suffix: IconButton(
                  icon: Icon(_showPass ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey),
                  onPressed: () => setState(() => _showPass = !_showPass),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                  if (v.length < 6) return 'يجب أن تكون 6 أحرف على الأقل';
                  return null;
                },
              ),
              const SizedBox(height: 10),

Padding(
  padding: const EdgeInsets.symmetric(horizontal: 15),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      // نسيت كلمة السر (يسار)
      InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ForgetPasswordPage()),
        ),
        child: Text(
          'هل نسيت كلمة السر ؟',
          style: GoogleFonts.cairo(
            fontSize: 15, fontWeight: FontWeight.w600,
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
),
              const SizedBox(height: 25),

              _loginBtn(),
              const SizedBox(height: 25),

              Padding(
                padding: const EdgeInsets.only(left: 98),
                child: Row(children: [
                  InkWell(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const PatientRegisterPage())),
                    child: Text('انشاء حساب',
                        style: GoogleFonts.cairo(
                            fontSize: 16, fontWeight: FontWeight.bold,
                            color: Colors.green)),
                  ),
                  const SizedBox(width: 5),
                  Text('مستخدم جديد ؟',
                      style: GoogleFonts.cairo(
                          fontSize: 16, fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                ]),
              ),
              const SizedBox(height: 20),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _rightLabel(String text, double rightPad) => Container(
    padding: EdgeInsets.only(right: rightPad),
    child: Text(text, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
  );

  Widget _loginBtn() => Center(
    child: SizedBox(
      height: 60, width: 380,
      child: ElevatedButton(
        onPressed: _loading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0165FB),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: _loading
            ? const SizedBox(width: 25, height: 25,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Text('تسجيل الدخول',
                style: GoogleFonts.cairo(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String                hint,
    bool                           obscure  = false,
    TextInputType                  keyboard = TextInputType.text,
    Widget?                        suffix,
    String? Function(String?)?     validator,
  }) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextFormField(
        controller:   controller,
        obscureText:  obscure,
        keyboardType: keyboard,
        validator:    validator,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 18),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          filled:         true,
          fillColor:      Colors.grey.shade100,
          suffixIcon:     suffix,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Color(0xFF0165FB), width: 1.4)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Colors.red)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Colors.red, width: 1.4)),
        ),
      ),
    );
}