import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';


// ══════════════════════════════════════════════════════════════════
// GOVERNORATE → CITIES DATA
// ══════════════════════════════════════════════════════════════════
class GovernorateCities {
  static const Map<String, String> governorates = {
    'Cairo':        'القاهرة',
    'Giza':         'الجيزة',
    'Alexandria':   'الإسكندرية',
    'Qalyubia':     'القليوبية',
    'Beheira':      'البحيرة',
    'Gharbia':      'الغربية',
    'Monufia':      'المنوفية',
    'Sharqia':      'الشرقية',
    'KafrElSheikh': 'كفر الشيخ',
    'Damietta':     'دمياط',
    'Dakahlia':     'الدقهلية',
    'Fayoum':       'الفيوم',
    'BeniSuef':     'بني سويف',
    'Minya':        'المنيا',
    'Assiut':       'أسيوط',
    'Sohag':        'سوهاج',
    'Qena':         'قنا',
    'Aswan':        'أسوان',
    'Luxor':        'الأقصر',
    'RedSea':       'البحر الأحمر',
    'SouthSinai':   'جنوب سيناء',
    'NorthSinai':   'شمال سيناء',
    'Matrouh':      'مطروح',
    'NewValley':    'الوادي الجديد',
    'PortSaid':     'بورسعيد',
    'Suez':         'السويس',
    'Ismailia':     'الإسماعيلية',
  };

  static const Map<String, List<String>> cities = {
    'Cairo':        ['القاهرة','مدينة نصر','حلوان','مصر الجديدة','شبرا','المعادي','عين شمس','المطرية','الزيتون','التجمع الخامس','الرحاب','مدينتي','القاهرة الجديدة','السلام','المرج','بدر','الأميرية','الوايلي','روض الفرج'],
    'Giza':         ['الجيزة','الهرم','6 أكتوبر','الشيخ زايد','العمرانية','فيصل','بولاق الدكرور','الدقي','المهندسين','الوراق','كرداسة','أبو النمرس','الحوامدية','البدرشين','العياط','إمبابة','أوسيم'],
    'Alexandria':   ['الإسكندرية','سيدي جابر','المنتزه','العجمي','محرم بك','باب شرق','العامرية','برج العرب','المعموره','الرمل','لوران','كليوباترا','سيدي بشر','أبو قير','الدخيلة'],
    'Qalyubia':     ['القليوبية','بنها','قليوب','شبرا الخيمة','القناطر الخيرية','طوخ','الخانكة','كفر شكر','الخصوص','أبو زعبل','العبور'],
    'Beheira':      ['البحيرة','دمنهور','كفر الدوار','رشيد','إيتاي البارود','أبو حمص','الدلنجات','شبراخيت','أبو المطامير','المحمودية','الرحمانية','حوش عيسى','كوم حمادة','وادي النطرون','النوبارية'],
    'Gharbia':      ['الغربية','طنطا','المحلة الكبرى','زفتى','السنطة','قطور','بسيون','سمنود','كفر الزيات'],
    'Monufia':      ['المنوفية','شبين الكوم','مينوف','أشمون','السادات','قويسنا','بركة السبع','تلا','الباجور','الشهداء'],
    'Sharqia':      ['الشرقية','الزقازيق','العاشر من رمضان','بلبيس','منيا القمح','أبو كبير','فاقوس','ديرب نجم','كفر صقر','أبو حماد','ههيا'],
    'KafrElSheikh': ['كفر الشيخ','دسوق','فوه','بلطيم','المطرية','سيدي سالم','الحامول','الرياض','مطوبس','قلين'],
    'Damietta':     ['دمياط','رأس البر','فارسكور','الزرقا','كفر سعد','عزبة البرج','السرو','الروضة'],
    'Dakahlia':     ['الدقهلية','المنصورة','طلخا','ميت غمر','أجا','المنزلة','السنبلاوين','دكرنس','بلقاس','شربين','نبروه'],
    'Fayoum':       ['الفيوم','سنورس','إطسا','يوسف الصديق','طامية','أبشواي'],
    'BeniSuef':     ['بني سويف','ناصر','إهناسيا','ببا','الفشن','سمسطا','الواسطى'],
    'Minya':        ['المنيا','ملوي','سمالوط','بني مزار','مغاغة','أبو قرقاص','العدوة','دير مواس'],
    'Assiut':       ['أسيوط','ديروط','منفلوط','القوصية','أبنوب','أبو تيج','الغنايم','البداري','صدفا'],
    'Sohag':        ['سوهاج','أخميم','جرجا','دار السلام','المراغة','طما','طهطا','البلينا','المنشاه'],
    'Qena':         ['قنا','نجع حمادي','قوص','دشنا','أبو تشت','فرشوط','الوقف','قفط','نقادة'],
    'Aswan':        ['أسوان','كوم أمبو','إدفو','نصر النوبة','دراو','أبو سمبل'],
    'Luxor':        ['الأقصر','إسنا','أرمنت','الطود','القرنة','البياضية'],
    'RedSea':       ['البحر الأحمر','الغردقة','سفاجا','القصير','مرسى علم','رأس غارب','الشلاتين'],
    'SouthSinai':   ['جنوب سيناء','شرم الشيخ','دهب','طابا','نويبع','سانت كاترين','رأس سدر'],
    'NorthSinai':   ['شمال سيناء','العريش','رفح','بئر العبد','الشيخ زويد','نخل'],
    'Matrouh':      ['مطروح','مرسى مطروح','سيوة','سيدي براني','الضبعة','السلوم','العلمين'],
    'NewValley':    ['الوادي الجديد','الخارجة','الداخلة','الفرافرة','بريس','موط'],
    'PortSaid':     ['بورسعيد','بورفؤاد','الزهور','الشرق','الغرب'],
    'Suez':         ['السويس','الجناين','عتاقة','الأربعين','فيصل'],
    'Ismailia':     ['الإسماعيلية','فايد','القنطرة','أبو صوير','التل الكبير'],
  };

  static List<String> getCities(String govKey) => cities[govKey] ?? [];
}

// ══════════════════════════════════════════════════════════════════
// EMAIL VERIFICATION PAGE
// ══════════════════════════════════════════════════════════════════
class EmailVerificationPage extends StatefulWidget {
  final String userId;
  final String newEmail;

  const EmailVerificationPage({
    super.key,
    required this.userId,
    required this.newEmail,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isLoading   = false;
  bool _isResending = false;

  @override
  void dispose() {
    for (final c in _otpControllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  String get _otpCode => _otpControllers.map((c) => c.text).join();

  void _showSnack(String msg, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // إعادة إرسال OTP عن طريق LoginPatientApiService
  Future<void> _resendOtp() async {
    setState(() => _isResending = true);
    try {
      final result = await LoginPatientApiService.sendConfirmationEmailType(
        userId: widget.userId,
        type:   'otp',
      );
      if (result['success'] == true) {
        _showSnack('تم إرسال كود جديد على بريدك الإلكتروني ✓', color: Colors.green);
      } else {
        _showSnack(result['message'] ?? 'فشل إعادة الإرسال', color: Colors.red);
      }
    } catch (e) {
      _showSnack('خطأ في الاتصال: $e', color: Colors.red);
    } finally {
      setState(() => _isResending = false);
    }
  }

  // التحقق من الـ OTP عن طريق VerifyEmailOTP
  Future<void> _verifyOtp() async {
    final otp = _otpCode;
    if (otp.length < 6) {
      _showSnack('يرجى إدخال الكود كاملاً', color: Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final uri = Uri.parse(
        'https://medix.runasp.net/api/Registeration/VerifyEmailOTP'
        '?UserId=${widget.userId}&Otp=$otp',
      );
      final res  = await http.post(uri, headers: {'accept': 'text/plain'});
      final body = json.decode(res.body);

      if (res.statusCode == 200 && body['iSucsses'] == true) {
        _showSnack('تم تأكيد البريد الإلكتروني بنجاح ✓', color: Colors.green);
        if (mounted) Navigator.pop(context, true);
      } else {
        _showSnack(body['message'] ?? 'كود غير صحيح', color: Colors.red);
      }
    } catch (e) {
      _showSnack('خطأ في الاتصال: $e', color: Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildOtpBox(int index) {
    return SizedBox(
      width: 46,
      height: 56,
      child: TextFormField(
        controller:   _otpControllers[index],
        focusNode:    _focusNodes[index],
        textAlign:    TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength:    1,
        style: GoogleFonts.cairo(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0165FB)),
        decoration: InputDecoration(
          counterText: '',
          filled:      true,
          fillColor:   Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0165FB), width: 2)),
        ),
        onChanged: (val) {
          if (val.isNotEmpty && index < 5) {
            _focusNodes[index + 1].requestFocus();
          } else if (val.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
          // لو اكتملت الـ 6 خانات → تحقق تلقائي
          if (_otpCode.length == 6) _verifyOtp();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0165FB),
        centerTitle: true,
        title: Text('تأكيد البريد الإلكتروني',
            style: GoogleFonts.cairo(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // أيقونة
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFF0165FB).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_unread_rounded,
                  size: 48, color: Color(0xFF0165FB)),
            ),
            const SizedBox(height: 24),

            Text('تحقق من بريدك الإلكتروني',
                style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
                textAlign: TextAlign.center),
            const SizedBox(height: 12),

            Text(
              'تم إرسال كود التحقق إلى\n${widget.newEmail}',
              style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),

            // مربعات الـ OTP
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (i) => [
                _buildOtpBox(i),
                if (i < 5) const SizedBox(width: 8),
              ]).expand((e) => e).toList(),
            ),
            const SizedBox(height: 32),

            // زرار التحقق
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _verifyOtp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0165FB),
                  disabledBackgroundColor: Colors.blue[200],
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                    : Text('تأكيد',
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),

            // إعادة إرسال
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('لم يصلك الكود؟  ',
                    style: GoogleFonts.cairo(color: Colors.grey[600])),
                GestureDetector(
                  onTap: _isResending ? null : _resendOtp,
                  child: _isResending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Color(0xFF0165FB)),
                        )
                      : Text('إعادة الإرسال',
                          style: GoogleFonts.cairo(
                              color: const Color(0xFF0165FB),
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// EDIT PROFILE PAGE
// ══════════════════════════════════════════════════════════════════
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey      = GlobalKey<FormState>();
  final _userNameCtrl = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _addressCtrl  = TextEditingController();

  bool    _isLoading     = false;
  String? _selectedGovKey;
  String? _selectedCity;
  File?   _pickedImage;
  String? _currentImageUrl;
  String  _originalEmail = ''; // ← الإيميل الأصلي للمقارنة

  List<String> get _availableCities =>
      _selectedGovKey == null ? [] : GovernorateCities.getCities(_selectedGovKey!);

  // ── Helpers ───────────────────────────────────────────────────
  String? _safeGovKey(String? raw) =>
      (raw != null && GovernorateCities.governorates.containsKey(raw)) ? raw : null;

  void _showSnack(String msg, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<String?> _getValidToken() async {
    final token = await LoginPatientApiService.getAccessToken();
    if (token == null || token.isEmpty) {
      _showSnack('انتهت الجلسة، يرجى تسجيل الدخول مجدداً', color: Colors.red);
      return null;
    }
    return token;
  }

  /// جيب الـ userId من الـ JWT token المحفوظ محلياً
  Future<String?> _getUserIdFromToken() async {
    final token = await LoginPatientApiService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final parts   = token.split('.');
      if (parts.length != 3) return null;
      final payload = base64Url.normalize(parts[1]);
      final claims  = json.decode(utf8.decode(base64Url.decode(payload)))
          as Map<String, dynamic>;
      // الـ claim الشائع للـ userId في ASP.NET Identity
      return (claims['sub'] ??
              claims['nameid'] ??
              claims['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'])
          ?.toString();
    } catch (_) {
      return null;
    }
  }

  // ── Lifecycle ─────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    LoginPatientApiService.initialize();
    _loadUserData();
  }

  @override
  void dispose() {
    _userNameCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  // ── API: Load Profile ─────────────────────────────────────────
  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final token = await _getValidToken();
      if (token == null) { setState(() => _isLoading = false); return; }

      final res = await http.get(
        Uri.parse('https://medix.runasp.net/api/Patient/Profile'),
        headers: {
          'accept':        'text/plain',
          'Authorization': 'Bearer $token',
          'Content-Type':  'application/json',
        },
      );

      if (res.statusCode == 200) {
        final data   = json.decode(res.body);
        final govKey = _safeGovKey(data['governorate'] as String?);
        final city   = data['city'] as String? ?? '';

        setState(() {
          _userNameCtrl.text = data['userName'] ?? '';
          _emailCtrl.text    = data['email']    ?? '';
          _originalEmail     = data['email']    ?? ''; // ← احفظ الأصلي
          _addressCtrl.text  = data['address']  ?? '';
          _currentImageUrl   = data['img']       as String?;
          _selectedGovKey    = govKey;
          _selectedCity      = (govKey != null &&
                  GovernorateCities.getCities(govKey).contains(city))
              ? city
              : null;
        });
      } else if (res.statusCode == 401) {
        _showSnack('انتهت الجلسة، يرجى تسجيل الدخول مجدداً', color: Colors.red);
      } else {
        _showSnack('فشل تحميل البيانات: ${res.statusCode}', color: Colors.red);
      }
    } catch (e) {
      _showSnack('خطأ في الاتصال: $e', color: Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Image Picker ──────────────────────────────────────────────
  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text('اختر مصدر الصورة',
                style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF0165FB)),
              title: Text('الكاميرا', style: GoogleFonts.cairo()),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Color(0xFF0165FB)),
              title: Text('معرض الصور', style: GoogleFonts.cairo()),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null) return;
    final picked = await ImagePicker().pickImage(
      source: source, imageQuality: 80, maxWidth: 800,
    );
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  // ── API: Update Profile ───────────────────────────────────────
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final token = await _getValidToken();
      if (token == null) { setState(() => _isLoading = false); return; }

      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('https://medix.runasp.net/api/Authentication/UpdateProfile'),
      );
      request.headers.addAll({
        'accept':        'text/plain',
        'Authorization': 'Bearer $token',
      });
      request.fields['ProfileDTO.UserName']    = _userNameCtrl.text.trim();
      request.fields['ProfileDTO.Email']       = _emailCtrl.text.trim();
      request.fields['ProfileDTO.Governorate'] = _selectedGovKey ?? '';
      request.fields['ProfileDTO.City']        = _selectedCity   ?? '';
      request.fields['ProfileDTO.Address']     = _addressCtrl.text.trim();

      if (_pickedImage != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'ProfileDTO.Img', _pickedImage!.path,
        ));
      }

      final streamed = await request.send();
      final res      = await http.Response.fromStream(streamed);

      if (res.statusCode == 200) {
        final body         = json.decode(res.body);
        final isSuccess    = body['iSucsses'] == true;
        final newEmail     = _emailCtrl.text.trim();
        final emailChanged = newEmail != _originalEmail;

        if (isSuccess) {
          if (emailChanged) {
            // ── الإيميل اتغير → ابعت OTP وانتقل لصفحة التحقق ──
            await _sendOtpAndNavigate(newEmail);
          } else {
            _showSnack('تم تحديث البيانات بنجاح ✓', color: Colors.green);
            if (mounted) Navigator.pop(context, true);
          }
        } else {
          _showSnack(body['message'] ?? 'فشل التحديث', color: Colors.red);
        }
      } else if (res.statusCode == 401) {
        _showSnack('انتهت الجلسة، يرجى تسجيل الدخول مجدداً', color: Colors.red);
      } else {
        _showSnack('فشل التحديث: ${res.statusCode}', color: Colors.red);
      }
    } catch (e) {
      _showSnack('خطأ في الاتصال: $e', color: Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// بعد نجاح الـ Update → جيب userId من الـ JWT → ابعت OTP → انتقل لصفحة التحقق
  Future<void> _sendOtpAndNavigate(String newEmail) async {
    // ── جيب الـ userId من الـ JWT المحفوظ ──
    final userId = await _getUserIdFromToken();

    if (userId == null || userId.isEmpty) {
      _showSnack('لم نتمكن من إرسال كود التحقق، يرجى إعادة تسجيل الدخول',
          color: Colors.red);
      if (mounted) Navigator.pop(context, true);
      return;
    }

    // ── ابعت OTP عن طريق LoginPatientApiService ──
    final result = await LoginPatientApiService.sendConfirmationEmailType(
      userId: userId,
      type:   'otp',
    );

    if (result['success'] == true) {
      if (!mounted) return;
      // ── انتقل لصفحة التحقق ──
      final verified = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => EmailVerificationPage(
            userId:   userId,
            newEmail: newEmail,
          ),
        ),
      );

      if (verified == true && mounted) {
        Navigator.pop(context, true); // ارجع للصفحة السابقة بعد التحقق
      }
      // لو ما أكدش → يفضل في صفحة التعديل
    } else {
      _showSnack(result['message'] ?? 'فشل إرسال كود التحقق', color: Colors.red);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0165FB),
        centerTitle: true,
        title: Text('تعديل البيانات',
            style: GoogleFonts.cairo(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0165FB)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildAvatarSection(),
                    const SizedBox(height: 24),
                    _sectionLabel('البيانات الشخصية'),
                    _buildTextField(
                      controller: _userNameCtrl,
                      label:      'اسم المستخدم',
                      icon:       Icons.alternate_email,
                    ),
                    const SizedBox(height: 12),
                    _buildEmailField(), // ← فيلد الإيميل المخصص
                    const SizedBox(height: 20),
                    _sectionLabel('العنوان'),
                    _buildDropdown<String>(
                      value:   _selectedGovKey,
                      label:   'المحافظة',
                      icon:    Icons.map,
                      hint:    'اختر المحافظة',
                      items:   GovernorateCities.governorates.entries
                          .map((e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value,
                                    style: GoogleFonts.cairo(),
                                    textDirection: TextDirection.rtl),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() {
                        _selectedGovKey = val;
                        _selectedCity   = null;
                      }),
                      validator: (v) => v == null ? 'هذا الحقل مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    _buildDropdown<String>(
                      value:   _selectedCity,
                      label:   'المدينة',
                      icon:    Icons.location_city,
                      hint:    _selectedGovKey == null ? 'اختر المحافظة أولاً' : 'اختر المدينة',
                      items:   _availableCities
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c,
                                    style: GoogleFonts.cairo(),
                                    textDirection: TextDirection.rtl),
                              ))
                          .toList(),
                      onChanged: _selectedGovKey == null
                          ? null
                          : (val) => setState(() => _selectedCity = val),
                      validator: (v) => v == null ? 'هذا الحقل مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _addressCtrl,
                      label:      'العنوان التفصيلي',
                      icon:       Icons.location_on,
                      maxLines:   2,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width:  double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _updateProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:         const Color(0xFF0165FB),
                          disabledBackgroundColor: Colors.blue[200],
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('حفظ التعديلات',
                            style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // WIDGETS
  // ══════════════════════════════════════════════════════════════

  /// فيلد الإيميل مع تحذير لو اتغير
  Widget _buildEmailField() {
    final emailChanged = _emailCtrl.text.trim() != _originalEmail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextFormField(
          controller:   _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textAlign:    TextAlign.right,
          style:        GoogleFonts.cairo(),
          decoration:   _inputDecoration('البريد الإلكتروني', Icons.email),
          onChanged:    (_) => setState(() {}), // تحديث الـ hint فوراً
          validator: (v) {
            if (v == null || v.isEmpty) return 'هذا الحقل مطلوب';
            if (!v.contains('@')) return 'بريد إلكتروني غير صالح';
            return null;
          },
        ),
        if (emailChanged) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'سيتم إرسال كود تحقق على البريد الجديد عند الحفظ',
                style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: Colors.orange[700],
                    fontWeight: FontWeight.w500),
                textDirection: TextDirection.rtl,
              ),
              const SizedBox(width: 4),
              Icon(Icons.info_outline, size: 14, color: Colors.orange[700]),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAvatarSection() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 56,
            backgroundColor: Colors.grey[200],
            backgroundImage: _pickedImage != null
                ? FileImage(_pickedImage!) as ImageProvider
                : (_currentImageUrl != null && _currentImageUrl!.isNotEmpty
                    ? NetworkImage(_currentImageUrl!)
                    : null),
            child: (_pickedImage == null &&
                    (_currentImageUrl == null || _currentImageUrl!.isEmpty))
                ? const Icon(Icons.person, size: 56, color: Colors.grey)
                : null,
          ),
          Positioned(
            bottom: 0, right: 0,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color:  const Color(0xFF0165FB),
                  shape:  BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(text,
            style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600])),
      );

  InputDecoration _inputDecoration(String label, IconData icon) => InputDecoration(
        labelText:  label,
        labelStyle: GoogleFonts.cairo(),
        prefixIcon: Icon(icon, color: const Color(0xFF0165FB)),
        filled:     true,
        fillColor:  Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF0165FB), width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2)),
      );

  Widget _buildDropdown<T>({
    required T?                        value,
    required String                    label,
    required IconData                  icon,
    required String                    hint,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?)?        onChanged,
    required String? Function(T?)?     validator,
  }) =>
      DropdownButtonFormField<T>(
        value:         value,
        isExpanded:    true,
        decoration:    _inputDecoration(label, icon),
        hint:          Text(hint, style: GoogleFonts.cairo(color: Colors.grey)),
        items:         items,
        onChanged:     onChanged,
        validator:     validator,
        icon:          const Icon(Icons.keyboard_arrow_down, color: Color(0xFF0165FB)),
        dropdownColor: Colors.white,
        menuMaxHeight: 300,
        alignment:     AlignmentDirectional.centerEnd,
      );

  Widget _buildTextField({
    required TextEditingController controller,
    required String                label,
    required IconData              icon,
    TextInputType?                 keyboardType,
    int                            maxLines = 1,
    String? Function(String?)?     validator,
  }) =>
      TextFormField(
        controller:   controller,
        keyboardType: keyboardType,
        textAlign:    TextAlign.right,
        maxLines:     maxLines,
        style:        GoogleFonts.cairo(),
        decoration:   _inputDecoration(label, icon),
        validator:    validator ??
            (v) => (v == null || v.isEmpty) ? 'هذا الحقل مطلوب' : null,
      );
}