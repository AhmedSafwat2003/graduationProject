// lib/features/doctor/email_verification_page.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/doctor_api_service.dart';
import 'package:graduation_project/features/doctor/doctor_login_page.dart';

class EmailVerificationPage extends StatefulWidget {
  final String userId;
  final String email;

  const EmailVerificationPage({
    super.key,
    required this.userId,
    required this.email,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage>
    with SingleTickerProviderStateMixin {
  static const Color _primary = Color(0xFF0165FB);

  // ── OTP Controllers (6 boxes) ──────────────────────────────
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  // ── State ──────────────────────────────────────────────────
  String? _selectedType;
  bool _isSending   = false;
  bool _isSent      = false;
  bool _isVerifying = false;

  int    _countdown = 0;
  Timer? _timer;

  late AnimationController _animController;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    for (var c in _otpControllers) c.dispose();
    for (var f in _focusNodes)     f.dispose();
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    setState(() => _countdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _countdown--);
      if (_countdown <= 0) t.cancel();
    });
  }

  // ✅ إرسال رمز التحقق — endpoint: POST /api/Registeration/ConfirmationEmailType
  // Parameters: TypeDTO.UserId (query) + TypeDTO.Type (query) = "otp" أو "link"
  Future<void> _sendConfirmation(String type) async {
    setState(() { _isSending = true; _selectedType = type; });
    try {
      final result = await DoctorApiService.sendConfirmationEmailType(
        userId: widget.userId,
        type:   type,
      );
      if (!mounted) return;

      // ✅ الـ API يرجع { "iSucsses": true, "message": "...", ... }
      if (result['success'] == true) {
        setState(() => _isSent = true);
        _animController.forward(from: 0);
        _startCountdown();
        _showSnack(result['message'] ?? 'تم الإرسال بنجاح', Colors.green);
      } else {
        _showSnack(result['message'] ?? 'حدث خطأ في الإرسال', Colors.red);
        setState(() => _selectedType = null);
      }
    } catch (e) {
      print('❌ sendConfirmation error: $e');
      if (mounted) _showSnack('خطأ غير متوقع: ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ✅ التحقق بالـ OTP — endpoint: POST /api/Registeration/VerifyEmailOTP
  // Parameters: UserId (query) + Otp (query)
  Future<void> _verifyOtp() async {
    final otp = _otpControllers.map((c) => c.text).join();
    if (otp.length < 6) {
      _showSnack('يرجى إدخال الرمز كاملاً (6 أرقام)', Colors.orange);
      return;
    }
    setState(() => _isVerifying = true);
    try {
          final result = await DoctorApiService.verifyOtp(
          userId: widget.userId,
        otp:otp,
      );
      if (!mounted) return;

      if (result['success'] == true) {
        _showSnack('✅ تم تأكيد البريد الإلكتروني بنجاح! يمكنك تسجيل الدخول الآن', Colors.green);
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) _goToLogin();
      } else {
        _showSnack(result['message'] ?? 'رمز غير صحيح أو منتهي الصلاحية', Colors.red);
        for (var c in _otpControllers) c.clear();
        _focusNodes.first.requestFocus();
      }
    } catch (e) {
      print('❌ verifyOtp error: $e');
      if (mounted) _showSnack('خطأ غير متوقع: ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  // ✅ التنقل لصفحة اللوجن بعد التحقق (يمسح كل الـ stack)
  void _goToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DoctorLoginPage()),
      (route) => false,
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      duration:        const Duration(seconds: 3),
    ));
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty && index < 5) _focusNodes[index + 1].requestFocus();
    if (value.isEmpty   && index > 0)  _focusNodes[index - 1].requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation:       0,
        leading: IconButton(
          icon:      const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'تأكيد البريد الإلكتروني',
          style: GoogleFonts.cairo(
              color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              // ── Header ─────────────────────────────────
              Container(
                width: 90, height: 90,
                decoration: BoxDecoration(
                  color: _primary.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.mark_email_unread_outlined,
                    color: _primary, size: 44),
              ),
              const SizedBox(height: 20),
              Text('تحقق من بريدك الإلكتروني',
                  style: GoogleFonts.cairo(
                      fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 8),
              Text('سيتم إرسال رمز التحقق إلى',
                  style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey),
                  textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(widget.email,
                  style: GoogleFonts.cairo(
                      fontSize: 15, fontWeight: FontWeight.w600, color: _primary)),
              const SizedBox(height: 32),

              // ════════════════════════════════════════════
              // STEP 1 — اختيار الطريقة
              // ════════════════════════════════════════════
              if (!_isSent) ...[
                Text('اختر طريقة التحقق',
                    style: GoogleFonts.cairo(
                        fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 20),
                _MethodCard(
                  icon: Icons.pin_outlined, title: 'رمز OTP',
                  subtitle:     'سيصلك رمز مكون من 6 أرقام على إيميلك',
                  isSelected:   _selectedType == 'otp',
                  isLoading:    _isSending && _selectedType == 'otp',
                  onTap:        _isSending ? null : () => _sendConfirmation('otp'),
                  primaryColor: _primary,
                ),
                const SizedBox(height: 14),
                _MethodCard(
                  icon: Icons.link_rounded, title: 'رابط التحقق',
                  subtitle:     'سيصلك رابط مباشر على إيميلك للتفعيل',
                  isSelected:   _selectedType == 'link',
                  isLoading:    _isSending && _selectedType == 'link',
                  onTap:        _isSending ? null : () => _sendConfirmation('link'),
                  primaryColor: _primary,
                ),
              ],

              // ════════════════════════════════════════════
              // STEP 2A — OTP Entry
              // ════════════════════════════════════════════
              if (_isSent && _selectedType == 'otp')
                FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:        Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border:       Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(children: [
                        Icon(Icons.check_circle_outline,
                            color: Colors.green.shade600, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text('تم إرسال رمز OTP إلى إيميلك',
                            style: GoogleFonts.cairo(
                                fontSize: 14, color: Colors.green.shade700))),
                      ]),
                    ),
                    const SizedBox(height: 28),
                    Text('أدخل رمز التحقق',
                        style: GoogleFonts.cairo(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),

                    // 6 OTP Boxes
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (i) => _OtpBox(
                        controller:   _otpControllers[i],
                        focusNode:    _focusNodes[i],
                        onChanged:    (v) => _onOtpChanged(v, i),
                        primaryColor: _primary,
                      )),
                    ),
                    const SizedBox(height: 28),

                    // ✅ Verify button — يستخدم /api/Registeration/VerifyEmailOTP
                    SizedBox(
                      width: double.infinity, height: 54,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _verifyOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                        child: _isVerifying
                            ? const SizedBox(
                                width: 24, height: 24,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5))
                            : Text('تحقق وتفعيل الحساب',
                                style: GoogleFonts.cairo(
                                    fontSize:   18,
                                    fontWeight: FontWeight.bold,
                                    color:      Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Resend
                    _countdown > 0
                        ? Text('يمكنك إعادة الإرسال بعد $_countdown ثانية',
                            style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey))
                        : TextButton(
                            onPressed: () {
                              setState(() {
                                _isSent = false;
                                for (var c in _otpControllers) c.clear();
                              });
                              _sendConfirmation('otp');
                            },
                            child: Text('إعادة إرسال الرمز',
                                style: GoogleFonts.cairo(
                                    color: _primary, fontSize: 14,
                                    fontWeight: FontWeight.bold)),
                          ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        _isSent = false; _selectedType = null;
                        _animController.reset();
                        for (var c in _otpControllers) c.clear();
                      }),
                      child: Text('تغيير طريقة التحقق',
                          style: GoogleFonts.cairo(
                              color: Colors.grey, fontSize: 13,
                              decoration: TextDecoration.underline)),
                    ),
                  ]),
                ),

              // ════════════════════════════════════════════
              // STEP 2B — Link Sent
              // ════════════════════════════════════════════
              if (_isSent && _selectedType == 'link')
                FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(children: [
                    Container(
                      padding:    const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color:        _primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border:       Border.all(color: _primary.withOpacity(0.2)),
                      ),
                      child: Column(children: [
                        Icon(Icons.mail_outline, color: _primary, size: 50),
                        const SizedBox(height: 16),
                        Text('تم إرسال رابط التحقق!',
                            style: GoogleFonts.cairo(
                                fontSize: 18, fontWeight: FontWeight.bold, color: _primary)),
                        const SizedBox(height: 8),
                        Text(
                          'افتح بريدك الإلكتروني واضغط على الرابط لتفعيل حسابك،\nثم ارجع هنا واضغط "تم التفعيل"',
                          style: GoogleFonts.cairo(
                              fontSize: 14, color: Colors.grey.shade600),
                          textAlign: TextAlign.center,
                        ),
                      ]),
                    ),
                    const SizedBox(height: 24),

                    // ✅ زر "تم التفعيل" — ينتقل مباشرة للوجن
                    SizedBox(
                      width: double.infinity, height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _goToLogin,
                        icon:  const Icon(Icons.login, color: Colors.white),
                        label: Text('تم التفعيل — سجّل الدخول',
                            style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _countdown > 0
                        ? Text('يمكنك إعادة الإرسال بعد $_countdown ثانية',
                            style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey))
                        : OutlinedButton.icon(
                            onPressed: () {
                              setState(() => _isSent = false);
                              _sendConfirmation('link');
                            },
                            icon:  const Icon(Icons.refresh, color: _primary),
                            label: Text('إعادة إرسال الرابط',
                                style: GoogleFonts.cairo(color: _primary)),
                            style: OutlinedButton.styleFrom(
                              side:  const BorderSide(color: _primary),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                            ),
                          ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => setState(() {
                        _isSent = false; _selectedType = null;
                        _animController.reset();
                      }),
                      child: Text('تغيير طريقة التحقق',
                          style: GoogleFonts.cairo(
                              color: Colors.grey, fontSize: 14,
                              decoration: TextDecoration.underline)),
                    ),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Widget: بطاقة اختيار طريقة التحقق
// ════════════════════════════════════════════════════════════
class _MethodCard extends StatelessWidget {
  final IconData      icon;
  final String        title;
  final String        subtitle;
  final bool          isSelected;
  final bool          isLoading;
  final VoidCallback? onTap;
  final Color         primaryColor;

  const _MethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.isLoading,
    required this.onTap,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:  const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withOpacity(0.08)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey.shade200,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [BoxShadow(
                  color: primaryColor.withOpacity(0.12),
                  blurRadius: 10, offset: const Offset(0, 4))]
              : [],
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: isSelected ? primaryColor : Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: isLoading
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      color: isSelected ? Colors.white : primaryColor,
                      strokeWidth: 2,
                    ))
                : Icon(icon,
                    color: isSelected ? Colors.white : Colors.grey.shade500,
                    size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.cairo(
                        fontSize: 16, fontWeight: FontWeight.bold,
                        color: isSelected ? primaryColor : Colors.black87)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.cairo(
                        fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          if (isSelected)
            Icon(Icons.check_circle, color: primaryColor, size: 22),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Widget: مربع إدخال OTP
// ════════════════════════════════════════════════════════════
class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode             focusNode;
  final void Function(String) onChanged;
  final Color                 primaryColor;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46, height: 54,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: TextField(
        controller:      controller,
        focusNode:       focusNode,
        textAlign:       TextAlign.center,
        keyboardType:    TextInputType.number,
        maxLength:       1,
        onChanged:       onChanged,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.cairo(
            fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor),
        decoration: InputDecoration(
          counterText:    '',
          contentPadding: EdgeInsets.zero,
          filled:         true,
          fillColor: controller.text.isNotEmpty
              ? primaryColor.withOpacity(0.08)
              : Colors.grey.shade100,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: primaryColor, width: 2),
          ),
        ),
      ),
    );
  }
}