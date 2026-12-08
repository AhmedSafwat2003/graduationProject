import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/auth_api_service.dart';

/// صفحة تغيير كلمة المرور
/// تستخدم: PUT /api/Authentication/ChangePasssword
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({Key? key}) : super(key: key);

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey    = GlobalKey<FormState>();
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showOld     = false;
  bool _showNew     = false;
  bool _showConfirm = false;
  bool _isLoading   = false;

  @override
  void dispose() {
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── منطق متطلبات كلمة المرور ─────────────────────────────────
  bool get _hasMinLength   => _newPassCtrl.text.length >= 6;
  bool get _hasUppercase   => _newPassCtrl.text.contains(RegExp(r'[A-Z]'));
  bool get _hasDigit       => _newPassCtrl.text.contains(RegExp(r'[0-9]'));
  bool get _hasSpecialChar =>
      _newPassCtrl.text.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));

  // ── تغيير كلمة المرور ────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await AuthApiService.changePassword(
        oldPassword: _oldPassCtrl.text,
        newPassword: _newPassCtrl.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSnack(result['message'] ?? 'تم تغيير كلمة المرور بنجاح ✅',
            Colors.green);
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) Navigator.pop(context);
      } else {
        _showSnack(
          result['message'] ?? 'فشل تغيير كلمة المرور، تحقق من كلمة المرور القديمة',
          Colors.red,
        );
      }
    } catch (e) {
      if (mounted) _showSnack('حدث خطأ: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('تغيير كلمة المرور',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF9C27B0),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          onChanged: () => setState(() {}), // لتحديث مؤشرات القوة
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── أيقونة ──────────────────────────────────────
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E5F5),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF9C27B0).withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 6)),
                    ],
                  ),
                  child: const Icon(Icons.lock_reset_outlined,
                      color: Color(0xFF9C27B0), size: 48),
                ),
              ),

              const SizedBox(height: 16),

              const Center(
                child: Text(
                  'أدخل كلمة المرور الحالية ثم كلمة المرور الجديدة',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 28),

              // ── كلمة المرور الحالية ─────────────────────────
              _buildPassField(
                controller: _oldPassCtrl,
                label:      'كلمة المرور الحالية',
                icon:       Icons.lock_outline,
                showPass:   _showOld,
                onToggle:   () => setState(() => _showOld = !_showOld),
                accentColor: const Color(0xFF9C27B0),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'كلمة المرور الحالية مطلوبة' : null,
              ),

              const SizedBox(height: 16),

              // ── كلمة المرور الجديدة ─────────────────────────
              _buildPassField(
                controller: _newPassCtrl,
                label:      'كلمة المرور الجديدة',
                icon:       Icons.lock_open_outlined,
                showPass:   _showNew,
                onToggle:   () => setState(() => _showNew = !_showNew),
                accentColor: const Color(0xFF9C27B0),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'كلمة المرور الجديدة مطلوبة';
                  if (v.length < 6) return 'يجب أن تكون 6 أحرف على الأقل';
                  if (!_hasUppercase) return 'يجب أن تحتوي على حرف كبير';
                  if (!_hasDigit) return 'يجب أن تحتوي على رقم';
                  return null;
                },
              ),

              // ── مؤشرات قوة كلمة المرور ──────────────────────
              if (_newPassCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 10),
                _PasswordStrengthIndicator(
                  hasMinLength:   _hasMinLength,
                  hasUppercase:   _hasUppercase,
                  hasDigit:       _hasDigit,
                  hasSpecialChar: _hasSpecialChar,
                ),
              ],

              const SizedBox(height: 16),

              // ── تأكيد كلمة المرور ───────────────────────────
              _buildPassField(
                controller: _confirmCtrl,
                label:      'تأكيد كلمة المرور الجديدة',
                icon:       Icons.verified_outlined,
                showPass:   _showConfirm,
                onToggle:   () => setState(() => _showConfirm = !_showConfirm),
                accentColor: const Color(0xFF9C27B0),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'تأكيد كلمة المرور مطلوب';
                  if (v != _newPassCtrl.text) return 'كلمتا المرور غير متطابقتين';
                  return null;
                },
              ),

              const SizedBox(height: 32),

              // ── زر التغيير ──────────────────────────────────
              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submit,
                  icon: _isLoading
                      ? const SizedBox(
                          width:  20,
                          height: 20,
                          child:  CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _isLoading ? 'جاري التغيير...' : 'تغيير كلمة المرور',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9C27B0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                height: 54,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF9C27B0)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('إلغاء',
                      style: TextStyle(
                          color: Color(0xFF9C27B0),
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ── مساعدات ──────────────────────────────────────────────────

  Widget _buildPassField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool showPass,
    required VoidCallback onToggle,
    required Color accentColor,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF444444))),
        const SizedBox(height: 6),
        TextFormField(
          controller:  controller,
          obscureText: !showPass,
          textAlign:   TextAlign.right,
          validator:   validator,
          decoration: InputDecoration(
            filled:    true,
            fillColor: Colors.white,
            prefixIcon: Icon(icon, color: accentColor, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                showPass ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey,
                size: 20,
              ),
              onPressed: onToggle,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accentColor, width: 1.6)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red)),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.6)),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  مؤشر قوة كلمة المرور
// ─────────────────────────────────────────────────────────────

class _PasswordStrengthIndicator extends StatelessWidget {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  const _PasswordStrengthIndicator({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  int get _score =>
      (hasMinLength ? 1 : 0) +
      (hasUppercase ? 1 : 0) +
      (hasDigit ? 1 : 0) +
      (hasSpecialChar ? 1 : 0);

  Color get _barColor {
    if (_score <= 1) return Colors.red;
    if (_score == 2) return Colors.orange;
    if (_score == 3) return Colors.amber;
    return Colors.green;
  }

  String get _label {
    if (_score <= 1) return 'ضعيفة';
    if (_score == 2) return 'متوسطة';
    if (_score == 3) return 'جيدة';
    return 'قوية';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_label,
                  style: TextStyle(
                      color: _barColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
              const Text('قوة كلمة المرور:',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _score / 4,
              backgroundColor: Colors.grey.shade200,
              color: _barColor,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          _CheckRow(label: '٦ أحرف على الأقل', passed: hasMinLength),
          _CheckRow(label: 'حرف كبير (A-Z)',   passed: hasUppercase),
          _CheckRow(label: 'رقم (0-9)',         passed: hasDigit),
          _CheckRow(label: 'رمز خاص (!@#...)',  passed: hasSpecialChar),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final bool   passed;
  const _CheckRow({required this.label, required this.passed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: passed ? Colors.green.shade700 : Colors.grey)),
          const SizedBox(width: 6),
          Icon(
            passed ? Icons.check_circle : Icons.radio_button_unchecked,
            size:  14,
            color: passed ? Colors.green : Colors.grey,
          ),
        ],
      ),
    );
  }
}