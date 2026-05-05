import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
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

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // TODO: GET /api/user/settings
      final response = await http.get(
        Uri.parse('https://your-api.com/api/user/settings'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _notificationsEnabled = data['notificationsEnabled'] ?? true;
          _emailNotifications = data['emailNotifications'] ?? true;
          _smsNotifications = data['smsNotifications'] ?? false;
          _selectedLanguage = data['language'] ?? 'ar';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    try {
      // TODO: PUT /api/user/settings
      final response = await http.put(
        Uri.parse('https://your-api.com/api/user/settings'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'notificationsEnabled': _notificationsEnabled,
          'emailNotifications': _emailNotifications,
          'smsNotifications': _smsNotifications,
          'language': _selectedLanguage,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حفظ الإعدادات بنجاح', style: GoogleFonts.cairo()),
              backgroundColor: Colors.green,
            ),
          );
        }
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
        backgroundColor: Color(0xFF0165FB),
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
                      onTap: () {
                        _navigateToChangePassword();
                      },
                    ),
                    _buildActionTile(
                      title: 'المصادقة الثنائية',
                      icon: Icons.security,
                      onTap: () {
                        // TODO: Navigate to 2FA settings
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSection(
                  title: 'الحساب',
                  children: [
                    _buildActionTile(
                      title: 'حذف الحساب',
                      icon: Icons.delete_forever,
                      iconColor: Colors.red,
                      titleColor: Colors.red,
                      onTap: () {
                        _showDeleteAccountDialog();
                      },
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
        activeColor: Color(0xFF0165FB),
      ),
      trailing: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Color(0xFF0165FB).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: Color(0xFF0165FB),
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
          ? Icon(Icons.check_circle, color: Color(0xFF0165FB))
          : Icon(Icons.circle_outlined, color: Colors.grey),
      trailing: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Color(0xFF0165FB).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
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
          color: isSelected ? Color(0xFF0165FB) : Colors.black87,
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
          color: (iconColor ?? Color(0xFF0165FB)).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: iconColor ?? Color(0xFF0165FB),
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

  void _navigateToChangePassword() {
    // TODO: Navigate to change password page
    print("Navigate to Change Password");
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: DELETE /api/user/account
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('حذف الحساب', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }
}