// lib/features/patient/BottomPages/Profile/change_password_page.dart

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey     = GlobalKey<FormState>();
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showOld     = false;
  bool _showNew     = false;
  bool _showConfirm = false;
  bool _loading     = false;

  // ── PUT /api/Authentication/ChangePasssword ──────────────────
  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final token = await LoginPatientApiService.getAccessToken();

      if (token == null || token.isEmpty) {
        _snack('يجب تسجيل الدخول أولاً', Colors.red);
        return;
      }

      final dio = Dio(
        BaseOptions(
          baseUrl: 'https://medix.runasp.net',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

      final response = await dio.put(
        '/api/Authentication/ChangePasssword',
        data: FormData.fromMap({
          'PasswordDTO.OldPassword': _oldPassCtrl.text,
          'PasswordDTO.NewPassword': _newPassCtrl.text,
        }),
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = response.data;
        bool success = false;

        if (data is Map) {
          success = data['iSucsses'] == true ||
                    data['isSuccess'] == true ||
                    data['isSuucessed'] == true;
        }

        if (success) {
          _snack('تم تغيير كلمة المرور بنجاح ✅', Colors.green);
          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted) Navigator.pop(context);
        } else {
          final msg = (data is Map)
              ? (data['message'] ??
                 (data['errors'] as List?)?.join('\n') ??
                 'فشل تغيير كلمة المرور')
              : 'فشل تغيير كلمة المرور';
          _snack(msg.toString(), Colors.red);
        }
      } else if (response.statusCode == 401) {
        _snack('انتهت الجلسة، يرجى تسجيل الدخول مجدداً', Colors.orange);
      } else {
        final data = response.data;
        String msg = 'حدث خطأ (${response.statusCode})';
        if (data is Map) {
          msg = data['message'] ?? data['title'] ?? msg;
          if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
            msg = (data['errors'] as List).join('\n');
          }
        } else if (data is String && data.isNotEmpty) {
          msg = data;
        }
        _snack(msg, Colors.red);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        _snack('انتهت مهلة الاتصال', Colors.red);
      } else if (e.response != null) {
        final d = e.response?.data;
        String msg = 'حدث خطأ';
        if (d is Map) msg = d['message'] ?? d['title'] ?? msg;
        _snack(msg, Colors.red);
      } else {
        _snack('لا يوجد اتصال بالإنترنت', Colors.red);
      }
    } catch (e) {
      if (mounted) _snack('خطأ غير متوقع', Colors.red);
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

  // ── Validators ───────────────────────────────────────────────
  String? _validateOldPassword(String? v) {
    if (v == null || v.isEmpty) return 'كلمة المرور الحالية مطلوبة';
    return null;
  }

  String? _validateNewPassword(String? v) {
    if (v == null || v.isEmpty) return 'كلمة المرور الجديدة مطلوبة';
    if (v.length < 6)           return 'يجب أن تكون 6 أحرف على الأقل';
    if (v == _oldPassCtrl.text) return 'يجب أن تختلف كلمة المرور الجديدة عن الحالية';
    return null;
  }

  String? _validateConfirm(String? v) {
    if (v == null || v.isEmpty)     return 'تأكيد كلمة المرور مطلوب';
    if (v != _newPassCtrl.text)     return 'كلمتا المرور غير متطابقتين';
    return null;
  }

  @override
  void dispose() {
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── UI ───────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0165FB),
        centerTitle: true,
        title: Text(
          'تغيير كلمة المرور',
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(height: 10),

              // ── أيقونة إرشادية ──
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0165FB).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_reset,
                    size: 46,
                    color: Color(0xFF0165FB),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'أدخل كلمة المرور الحالية والجديدة',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // ── Card الحقول ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // كلمة المرور الحالية
                    _label('كلمة المرور الحالية'),
                    const SizedBox(height: 8),
                    _passField(
                      controller: _oldPassCtrl,
                      hint:       'أدخل كلمة مرورك الحالية',
                      show:       _showOld,
                      onToggle:   () => setState(() => _showOld = !_showOld),
                      validator:  _validateOldPassword,
                    ),
                    const SizedBox(height: 20),

                    // كلمة المرور الجديدة
                    _label('كلمة المرور الجديدة'),
                    const SizedBox(height: 8),
                    _passField(
                      controller: _newPassCtrl,
                      hint:       'أدخل كلمة مرورك الجديدة',
                      show:       _showNew,
                      onToggle:   () => setState(() => _showNew = !_showNew),
                      validator:  _validateNewPassword,
                    ),
                    const SizedBox(height: 20),

                    // تأكيد كلمة المرور
                    _label('تأكيد كلمة المرور الجديدة'),
                    const SizedBox(height: 8),
                    _passField(
                      controller: _confirmCtrl,
                      hint:       'أعد إدخال كلمة المرور الجديدة',
                      show:       _showConfirm,
                      onToggle:   () => setState(() => _showConfirm = !_showConfirm),
                      validator:  _validateConfirm,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── تلميح الأمان ──
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'استخدم مزيجاً من الحروف والأرقام والرموز لكلمة مرور أقوى.',
                        textAlign: TextAlign.right,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.info_outline,
                        color: Colors.blue.shade400, size: 18),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // ── زر الحفظ ──
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _changePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0165FB),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3),
                        )
                      : Text(
                          'حفظ كلمة المرور',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Widgets مساعدة ──────────────────────────────────────────
  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      );

  Widget _passField({
    required TextEditingController controller,
    required String                hint,
    required bool                  show,
    required VoidCallback          onToggle,
    required String? Function(String?) validator,
  }) =>
      TextFormField(
        controller:  controller,
        obscureText: !show,
        textAlign:   TextAlign.right,
        validator:   validator,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          filled:         true,
          fillColor:      Colors.grey.shade50,
          prefixIcon: IconButton(
            icon: Icon(
              show ? Icons.visibility : Icons.visibility_off,
              color: Colors.grey,
              size: 20,
            ),
            onPressed: onToggle,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Color(0xFF0165FB), width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Colors.red, width: 1.4),
          ),
        ),
      );
}