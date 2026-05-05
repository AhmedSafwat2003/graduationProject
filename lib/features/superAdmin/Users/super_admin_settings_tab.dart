// lib/features/super_admin/dashboard/super_admin_settings_tab.dart
// ─── Tab 5: Settings ─────────────────────────────────────────────────────────

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_api_service.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _formKey      = GlobalKey<FormState>();
  final _curPwCtrl    = TextEditingController();
  final _newEmailCtrl = TextEditingController();
  final _newUserCtrl  = TextEditingController();
  final _newPwCtrl    = TextEditingController();
  final _confPwCtrl   = TextEditingController();
  bool _loading = false;
  bool _showPw  = false;

  @override
  void dispose() {
    _curPwCtrl.dispose();
    _newEmailCtrl.dispose();
    _newUserCtrl.dispose();
    _newPwCtrl.dispose();
    _confPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final token = await SuperAdminApiService.getAccessToken();
      final dio   = Dio(BaseOptions(baseUrl: kBase));
      final res   = await dio.put(
        '/api/SuperAdmin/ChangeSuperAdmin',
        data: {
          'currentPassword':    _curPwCtrl.text,
          'newEmail':           _newEmailCtrl.text,
          'newUserName':        _newUserCtrl.text,
          'newPassword':        _newPwCtrl.text,
          'confirmNewPassword': _confPwCtrl.text,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (mounted) {
        final ok = res.data['iSucsses'] == true;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            ok ? 'تم التحديث بنجاح ✓' : res.data['message'] ?? 'حدث خطأ',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: ok ? kGreen : kRed,
        ));
        if (ok) {
          _curPwCtrl.clear();
          _newPwCtrl.clear();
          _confPwCtrl.clear();
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('حدث خطأ في التحديث', style: GoogleFonts.cairo()),
          backgroundColor: kRed,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScroll(
      title:    'الإعدادات',
      subtitle: 'تعديل بيانات حساب السوبر أدمن',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05),
                blurRadius: 12, offset: const Offset(0, 2))
          ],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('تغيير بيانات الحساب'),
              const SizedBox(height: 16),
              AppField(
                ctrl:      _curPwCtrl,
                label:     'كلمة السر الحالية',
                hint:      '••••••••',
                obscure:   !_showPw,
                validator: (v) => (v?.isEmpty ?? true) ? 'مطلوب' : null,
                suffix: IconButton(
                  icon: Icon(_showPw ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey),
                  onPressed: () => setState(() => _showPw = !_showPw),
                ),
              ),
              const SizedBox(height: 14),
              AppField(
                ctrl:      _newEmailCtrl,
                label:     'البريد الإلكتروني الجديد',
                hint:      'superadmin@medix.com',
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'بريد غير صحيح' : null,
              ),
              const SizedBox(height: 14),
              AppField(
                ctrl:      _newUserCtrl,
                label:     'اسم المستخدم الجديد',
                hint:      'dr_sf',
                validator: (v) => (v?.isEmpty ?? true) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 14),
              AppField(
                ctrl:      _newPwCtrl,
                label:     'كلمة السر الجديدة',
                hint:      '••••••••',
                obscure:   true,
                validator: (v) =>
                    (v == null || v.length < 8) ? 'أقل 8 أحرف' : null,
              ),
              const SizedBox(height: 14),
              AppField(
                ctrl:      _confPwCtrl,
                label:     'تأكيد كلمة السر',
                hint:      '••••••••',
                obscure:   true,
                validator: (v) => v != _newPwCtrl.text
                    ? 'كلمتا السر غير متطابقتان'
                    : null,
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPurple,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2)
                      : Text('حفظ التغييرات',
                          style: GoogleFonts.cairo(
                              fontSize:   16,
                              fontWeight: FontWeight.w700,
                              color:      Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}