import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/selectionPage/role_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/change_password_page.dart';

/// ════════════════════════════════════════════════════════════
/// ملاحظة مهمة:
/// لا يوجد في الـ Backend (medix.runasp.net) أي endpoint اسمه
/// /api/user/settings أو /api/user/account حتى الآن.
/// لذلك تم تخزين تفضيلات الإشعارات/اللغة محليًا (SharedPreferences)
/// بدل استدعاء API غير موجود كان يفشل بصمت.
/// لما يبقى عندك endpoint حقيقي لكل واحدة من دول، استبدل
/// التعليقات اللي مكتوب فيها "TODO: API حقيقي" بكود Dio فعلي
/// بنفس أسلوب باقي الـ services (login_patient_api_service.dart).
/// ════════════════════════════════════════════════════════════
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const _kNotifKey = 'settings_notifications_enabled';
  static const _kEmailKey = 'settings_email_notifications';
  static const _kSmsKey = 'settings_sms_notifications';
  static const _kLangKey = 'settings_language';

  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  String _selectedLanguage = 'ar';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // ── تحميل الإعدادات (محليًا حاليًا) ─────────────────────────
  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _notificationsEnabled = prefs.getBool(_kNotifKey) ?? true;
        _emailNotifications = prefs.getBool(_kEmailKey) ?? true;
        _smsNotifications = prefs.getBool(_kSmsKey) ?? false;
        _selectedLanguage = prefs.getString(_kLangKey) ?? 'ar';
        _isLoading = false;
      });

      // TODO: API حقيقي - استبدل القراءة المحلية فوق باستدعاء
      // GET /api/user/settings (بعد توفّره في الباك إند) واملأ القيم منه.
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ── حفظ الإعدادات (محليًا حاليًا) ───────────────────────────
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kNotifKey, _notificationsEnabled);
      await prefs.setBool(_kEmailKey, _emailNotifications);
      await prefs.setBool(_kSmsKey, _smsNotifications);
      await prefs.setString(_kLangKey, _selectedLanguage);

      // TODO: API حقيقي - استبدل الحفظ المحلي فوق باستدعاء
      // PUT /api/user/settings (بعد توفّره في الباك إند) وابعت نفس القيم.

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ الإعدادات بنجاح', style: GoogleFonts.cairo()),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في حفظ الإعدادات: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0165FB),
        title: Text(
          'الإعدادات',
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSection(
                  title: 'الإشعارات',
                  children: [
                    _buildSwitchTile(
                      title: 'تفعيل الإشعارات',
                      subtitle: 'استقبال جميع أنواع الإشعارات',
                      value: _notificationsEnabled,
                      onChanged: (value) {
                        setState(() {
                          _notificationsEnabled = value;
                        });
                        _saveSettings();
                      },
                      icon: Icons.notifications,
                    ),
                    if (_notificationsEnabled) ...[
                      _buildSwitchTile(
                        title: 'إشعارات البريد الإلكتروني',
                        value: _emailNotifications,
                        onChanged: (value) {
                          setState(() {
                            _emailNotifications = value;
                          });
                          _saveSettings();
                        },
                        icon: Icons.email,
                      ),
                      _buildSwitchTile(
                        title: 'إشعارات الرسائل النصية',
                        value: _smsNotifications,
                        onChanged: (value) {
                          setState(() {
                            _smsNotifications = value;
                          });
                          _saveSettings();
                        },
                        icon: Icons.sms,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                _buildSection(
                  title: 'اللغة',
                  children: [
                    _buildLanguageTile('العربية', 'ar'),
                    _buildLanguageTile('English', 'en'),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSection(
                  title: 'الأمان',
                  children: [
                    _buildActionTile(
                      title: 'تغيير كلمة المرور',
                      icon: Icons.lock,
                      onTap: _navigateToChangePassword,
                    ),
                    _buildActionTile(
                      title: 'المصادقة الثنائية',
                      icon: Icons.security,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'هذه الميزة غير متاحة حالياً',
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSection(
                  title: 'الحساب',
                  children: [
                    _buildActionTile(
                      title: 'تسجيل الخروج من كل الأجهزة',
                      icon: Icons.logout,
                      onTap: _showLogoutAllDialog,
                    ),
                    _buildActionTile(
                      title: 'حذف الحساب',
                      icon: Icons.delete_forever,
                      iconColor: Colors.red,
                      titleColor: Colors.red,
                      onTap: _showDeleteAccountDialog,
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required String title,
    String? subtitle,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return ListTile(
      leading: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF0165FB),
      ),
      trailing: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF0165FB).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: const Color(0xFF0165FB),
          size: 22,
        ),
      ),
      title: Text(
        title,
        textAlign: TextAlign.right,
        style: GoogleFonts.cairo(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            )
          : null,
    );
  }

  Widget _buildLanguageTile(String language, String code) {
    final isSelected = _selectedLanguage == code;
    return ListTile(
      onTap: () {
        setState(() {
          _selectedLanguage = code;
        });
        _saveSettings();
      },
      leading: isSelected
          ? const Icon(Icons.check_circle, color: Color(0xFF0165FB))
          : const Icon(Icons.circle_outlined, color: Colors.grey),
      trailing: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF0165FB).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.language,
          color: Color(0xFF0165FB),
          size: 22,
        ),
      ),
      title: Text(
        language,
        textAlign: TextAlign.right,
        style: GoogleFonts.cairo(
          fontSize: 15,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          color: isSelected ? const Color(0xFF0165FB) : Colors.black87,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey[400],
      ),
      trailing: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? const Color(0xFF0165FB)).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: iconColor ?? const Color(0xFF0165FB),
          size: 22,
        ),
      ),
      title: Text(
        title,
        textAlign: TextAlign.right,
        style: GoogleFonts.cairo(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: titleColor ?? Colors.black87,
        ),
      ),
    );
  }

  // ✅ التعديل الأساسي: فعليًا بيفتح صفحة تغيير كلمة المرور
  void _navigateToChangePassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
    );
  }

  // ── تسجيل الخروج من كل الأجهزة (يستخدم endpoint اللوج أوت الحقيقي) ──
  void _showLogoutAllDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          'تسجيل الخروج',
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'سيتم تسجيل خروجك من هذا الجهاز. هل تريد الاستمرار؟',
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await LoginPatientApiService.logout();
              if (!mounted) return;
              // ✅ خروج صريح ومتحكم فيه إلى شاشة اختيار الدور
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('تسجيل الخروج', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          'حذف الحساب',
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من حذف حسابك؟ هذا الإجراء لا يمكن التراجع عنه.',
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: API حقيقي - لا يوجد حالياً DELETE /api/user/account
              // في الباك إند. لما يتوفر، استبدل هذا التعليق باستدعاء فعلي
              // عبر Dio بنفس أسلوب باقي الدوال في login_patient_api_service.dart
              // ثم نفّذ logout() ووجّه المستخدم لـ RoleSelectionPage.
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'حذف الحساب غير متاح حالياً، جرب لاحقاً',
                    style: GoogleFonts.cairo(),
                  ),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('حذف الحساب', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}