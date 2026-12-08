// lib/features/doctor/doctor_profile_screen.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/selectionPage/role_selection_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// ═══════════════════════════════════════════════════════════════
// GOVERNORATE & CITIES DATA
// ═══════════════════════════════════════════════════════════════

class GovernorateCities {
  static const Map<String, List<String>> data = {
    '1':  ['القاهرة','مدينة نصر','حلوان','مصر الجديدة','شبرا','المعادي','عين شمس','المطرية','الزيتون','التجمع الخامس','الرحاب','مدينتي','القاهرة الجديدة','السلام','المرج','بدر','الأميرية','الوايلي','روض الفرج','شبرا مصر','الزاوية الحمراء','الخليفة','الدرب الأحمر'],
    '2':  ['الجيزة','الهرم','6 أكتوبر','الشيخ زايد','العمرانية','فيصل','بولاق الدكرور','الدقي','المهندسين','الوراق','كرداسة','أبو النمرس','الحوامدية','البدرشين','العياط','أطفيح','الصف','المنيب','إمبابة','أوسيم','كفر غطاطي','منشأة القناطر'],
    '3':  ['الإسكندرية','سيدي جابر','المنتزه','العجمي','محرم بك','باب شرق','العامرية','برج العرب','المعموره','الرمل','لوران','كليوباترا','سيدي بشر','أبو قير','الدخيلة','الورديان','المكس'],
    '4':  ['القليوبية','بنها','قليوب','شبرا الخيمة','القناطر الخيرية','طوخ','الخانكة','كفر شكر','الخصوص','أبو زعبل','قها','العبور','بياض العرب'],
    '5':  ['البحيرة','دمنهور','كفر الدوار','رشيد','إيتاي البارود','أبو حمص','الدلنجات','شبراخيت','أبو المطامير','المحمودية','الرحمانية','حوش عيسى','كوم حمادة','بدر','وادي النطرون','النوبارية','أبو النجا','البرلس'],
    '6':  ['الغربية','طنطا','المحلة الكبرى','زفتى','السنطة','قطور','بسيون','سمنود','كفر الزيات','الباجور'],
    '7':  ['المنوفية','شبين الكوم','مينوف','أشمون','السادات','قويسنا','بركة السبع','تلا','الباجور','الشهداء','سرس الليان'],
    '8':  ['الشرقية','الزقازيق','العاشر من رمضان','بلبيس','منيا القمح','أبو كبير','فاقوس','ديرب نجم','كفر صقر','أبو حماد','القنايات','صان الحجر','ههيا','أولاد صقر'],
    '9':  ['كفر الشيخ','دسوق','فوه','بلطيم','المطرية','سيدي سالم','الحامول','الرياض','مطوبس','قلين','برج البرلس','سيدي غازي'],
    '10': ['دمياط','رأس البر','فارسكور','الزرقا','كفر سعد','عزبة البرج','السرو','الروضة','كفر البطيخ'],
    '11': ['الدقهلية','المنصورة','طلخا','ميت غمر','أجا','المنزلة','السنبلاوين','دكرنس','بلقاس','شربين','منية النصر','تمي الأمديد','نبروه','بني عبيد','ميت سلسيل'],
    '12': ['الفيوم','سنورس','إطسا','يوسف الصديق','طامية','أبشواي','الحادقة'],
    '13': ['بني سويف','ناصر','إهناسيا','ببا','الفشن','سمسطا','الواسطى','أبو صير'],
    '14': ['المنيا','ملوي','سمالوط','بني مزار','مغاغة','أبو قرقاص','العدوة','دير مواس','المنيا الجديدة'],
    '15': ['أسيوط','ديروط','منفلوط','القوصية','أبنوب','أبو تيج','الغنايم','ساحل سليم','البداري','صدفا','أسيوط الجديدة'],
    '16': ['سوهاج','أخميم','جرجا','دار السلام','المراغة','طما','طهطا','البلينا','المنشاه','ساقلتة','جهينة'],
    '17': ['قنا','نجع حمادي','قوص','دشنا','أبو تشت','فرشوط','الوقف','قفط','نقادة'],
    '18': ['أسوان','كوم أمبو','إدفو','نصر النوبة','دراو','أبو سمبل','كلابشة'],
    '19': ['الأقصر','إسنا','أرمنت','الطود','القرنة','البياضية'],
    '20': ['البحر الأحمر','الغردقة','سفاجا','القصير','مرسى علم','رأس غارب','الشلاتين'],
    '21': ['جنوب سيناء','شرم الشيخ','دهب','طابا','نويبع','سانت كاترين','رأس سدر','أبو رديس','أبو زنيمة'],
    '22': ['شمال سيناء','العريش','رفح','بئر العبد','الشيخ زويد','نخل','حسنة'],
    '23': ['مطروح','مرسى مطروح','سيوة','سيدي براني','الضبعة','السلوم','العلمين'],
    '24': ['الوادي الجديد','الخارجة','الداخلة','الفرافرة','بريس','موط'],
    '25': ['بورسعيد','بورفؤاد','الزهور','الشرق','الغرب','الجنوب','المناخ'],
    '26': ['السويس','الجناين','عتاقة','الأربعين','فيصل'],
    '27': ['الإسماعيلية','فايد','القنطرة','أبو صوير','التل الكبير','القنطرة غرب','القصاصين'],
  };

  static const Map<String, String> displayNames = {
    '1':'القاهرة','2':'الجيزة','3':'الإسكندرية','4':'القليوبية',
    '5':'البحيرة','6':'الغربية','7':'المنوفية','8':'الشرقية',
    '9':'كفر الشيخ','10':'دمياط','11':'الدقهلية','12':'الفيوم',
    '13':'بني سويف','14':'المنيا','15':'أسيوط','16':'سوهاج',
    '17':'قنا','18':'أسوان','19':'الأقصر','20':'البحر الأحمر',
    '21':'جنوب سيناء','22':'شمال سيناء','23':'مطروح',
    '24':'الوادي الجديد','25':'بورسعيد','26':'السويس','27':'الإسماعيلية',
  };

  // ✅ التعديل الأول: أسماء المحافظات بالإنجليزي المتوافقة مع خادم الـ API لعدم حدوث خطأ Validation
  static const Map<String, String> apiNames = {
    '1': 'Cairo',
    '2': 'Giza',
    '3': 'Alexandria',
    '4': 'Qalyubia',
    '5': 'Beheira',
    '6': 'Gharbia',
    '7': 'Monufia',
    '8': 'Sharqia',
    '9': 'KafrElSheikh',
    '10': 'Damietta',
    '11': 'Dakahlia',
    '12': 'Fayoum',
    '13': 'BeniSuef',
    '14': 'Minya',
    '15': 'Asyut',
    '16': 'Sohag',
    '17': 'Qena',
    '18': 'Aswan',
    '19': 'Luxor',
    '20': 'RedSea',
    '21': 'SouthSinai',
    '22': 'NorthSinai',
    '23': 'Matrouh',
    '24': 'NewValley',
    '25': 'PortSaid',
    '26': 'Suez',
    '27': 'Ismailia',
  };

  static String? keyByName(String name) {
    if (displayNames.containsKey(name)) return name;
    if (apiNames.containsKey(name)) return name;
    
    // ابحث بالاسم العربي
    for (final e in displayNames.entries) {
      if (e.value == name) return e.key;
    }
    // ابحث بالاسم الإنجليزي
    for (final e in apiNames.entries) {
      if (e.value.toLowerCase() == name.toLowerCase()) return e.key;
    }
    return null;
  }
}

// ═══════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════

class DoctorProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const DoctorProfileScreen({Key? key, required this.profileData})
      : super(key: key);

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen>
    with SingleTickerProviderStateMixin {
  static const Color _p = Color(0xFF0165FB);
  static const Color _bg = Color(0xFFF3F4F6);

  late TabController _tabController;
  late Map<String, dynamic> _data;

  // ─── Profile fields ──────────────────────────────────────────
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addressCtrl;

  // ─── Governorate / City dropdowns ───────────────────────────
  String? _selectedGovKey;
  String? _selectedCity;

  File? _pickedImage;
  bool _profileSaving = false;

  // ─── Password fields ─────────────────────────────────────────
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _passSaving = false;
  bool _showOld = false;
  bool _showNew = false;
  bool _showConfirm = false;

  // ─── OTP flow ────────────────────────────────────────────────
  bool _otpSent = false;
  bool _otpSending = false;
  bool _otpVerifying = false;
  final _otpCtrl = TextEditingController();
  String _pendingEmail = '';

  // ─── Price ───────────────────────────────────────────────────
  late TextEditingController _priceCtrl;
  bool _priceSaving = false;

  // ─── Location ────────────────────────────────────────────────
  late TextEditingController _latCtrl;
  late TextEditingController _lngCtrl;
  bool _locationSaving = false;
  bool _gettingLocation = false;

  // ─── Logout ──────────────────────────────────────────────────
  bool _loggingOut = false;

  static const _validDegrees = {
    'أخصائي', 'استشاري', 'دكتوراه', 'ماجستير', 'بكالوريوس',
    'Specialist', 'Consultant', 'Professor', 'MD', 'PhD', 'MBBS',
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _data = Map<String, dynamic>.from(widget.profileData);

    _nameCtrl    = TextEditingController(text: _data['fullName']?.toString() ?? '');
    _emailCtrl   = TextEditingController(text: _data['email']?.toString() ?? '');
    _addressCtrl = TextEditingController(text: _data['address']?.toString() ?? '');
    _priceCtrl   = TextEditingController(
        text: (_data['price'] as num?)?.toInt().toString() ?? '0');
    _latCtrl = TextEditingController(
        text: (_data['latitude'] as num?)?.toString() ?? '');
    _lngCtrl = TextEditingController(
        text: (_data['longitude'] as num?)?.toString() ?? '');

    final savedGov  = _data['governorate']?.toString() ?? '';
    final savedCity = _data['city']?.toString() ?? '';

    _selectedGovKey = GovernorateCities.keyByName(savedGov);

    if (_selectedGovKey != null) {
      final cities = GovernorateCities.data[_selectedGovKey] ?? [];
      _selectedCity = cities.contains(savedCity) ? savedCity : null;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _otpCtrl.dispose();
    _priceCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────
  Dio _dio() => Dio(BaseOptions(
      baseUrl: 'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15)));

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token') ??
        p.getString('access_token') ??
        p.getString('doctor_access_token');
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(err ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Expanded(
            child: Text(msg, style: GoogleFonts.cairo(color: Colors.white))),
      ]),
      backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  bool _isSuccess(dynamic body) {
    if (body is Map) {
      if (body.containsKey('iSucsses'))   return body['iSucsses'] == true;
      if (body.containsKey('isSuucessed')) return body['isSuucessed'] == true;
      return true;
    }
    if (body is bool) return body;
    return true;
  }

  String? _errorMessage(dynamic body) {
    if (body is Map) {
      final msg = body['message'] ?? body['Message'];
      if (msg != null && msg.toString().isNotEmpty) return msg.toString();
      if (body['errors'] is List && (body['errors'] as List).isNotEmpty) {
        return (body['errors'] as List).join('\n');
      }
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════
  // GET CURRENT LOCATION (GPS)
  // ═══════════════════════════════════════════════════════════════
  Future<void> _getCurrentLocation() async {
    setState(() => _gettingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _snack('خدمة الموقع غير مفعّلة، من فضلك فعّلها من الإعدادات', err: true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _snack('تم رفض صلاحية الموقع', err: true);
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        _snack('صلاحية الموقع محظورة، يرجى تفعيلها من إعدادات التطبيق', err: true);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      setState(() {
        _latCtrl.text = position.latitude.toStringAsFixed(6);
        _lngCtrl.text = position.longitude.toStringAsFixed(6);
      });
      _snack('تم تحديد موقعك الحالي ✅');
    } catch (e) {
      if (mounted) _snack('حدث خطأ أثناء تحديد الموقع', err: true);
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  // ── ✅ التعديل الثالث: فتح الخرائط بإزالة canLaunchUrl واستخدام geo: مباشرة ──
  Future<void> _openGoogleMaps() async {
    final lat = _latCtrl.text.isNotEmpty ? _latCtrl.text : '30.0444';
    final lng = _lngCtrl.text.isNotEmpty ? _lngCtrl.text : '31.2357';
    
    // استخدام البروتوكول الجغرافي المباشر الموصى به للهواتف الذكية
    final uri = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // Fallback في حال فشل الخيار الأول، نفتح الرابط التقليدي للمتصفح والخرائط
      final webUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
      try {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (err) {
        _snack('تعذر فتح تطبيق الخرائط', err: true);
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // UPDATE PROFILE
  // ═══════════════════════════════════════════════════════════════
  Future<void> _saveProfile() async {
    if (_selectedGovKey == null) {
      _snack('من فضلك اختر المحافظة', err: true);
      return;
    }
    if (_selectedCity == null) {
      _snack('من فضلك اختر المدينة', err: true);
      return;
    }

    final emailChanged =
        _emailCtrl.text.trim() != (_data['email']?.toString() ?? '');
    if (emailChanged) {
      _pendingEmail = _emailCtrl.text.trim();
      await _sendOtp();
      return;
    }
    await _doUpdateProfile();
  }

  Future<void> _doUpdateProfile() async {
    setState(() => _profileSaving = true);
    try {
      final token = await _token();
      if (token == null) {
        _snack('يجب تسجيل الدخول أولاً', err: true);
        return;
      }

      // ✅ التعديل الأول: جلب الاسم الإنجليزي المخصص للـ API بدلاً من العربي
      final govApiName = GovernorateCities.apiNames[_selectedGovKey] ?? '';
      final cityName = _selectedCity ?? '';

      // ✅ التعديل الثاني: إبقاء ProfileDTO.UserName كما هو من الـ data المحملة مسبقاً دون ربطه بحقل الاسم بالكامل
      final originalUserName = _data['userName']?.toString() ?? '';

      final formData = FormData.fromMap({
        'ProfileDTO.UserName':    originalUserName, 
        'ProfileDTO.Email':       _emailCtrl.text.trim(),
        'ProfileDTO.Governorate': govApiName, // تم إرسال الاسم الإنجليزي هنا
        'ProfileDTO.City':        cityName,
        'ProfileDTO.Address':     _addressCtrl.text.trim(),
        if (_pickedImage != null)
          'ProfileDTO.Img': await MultipartFile.fromFile(
            _pickedImage!.path,
            filename: 'profile.jpg',
          ),
      });

      final resp = await _dio().put(
        '/api/Authentication/UpdateProfile',
        data: formData,
        options: Options(
          headers: {
            'accept': 'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      if (resp.statusCode == 200 && _isSuccess(resp.data)) {
        setState(() {
          _data['fullName']    = _nameCtrl.text.trim();
          _data['email']       = _emailCtrl.text.trim();
          // يتم حفظ الاسم المعروض محلياً بالعربي ليعمل الـ Dropdown بشكل صحيح
          _data['governorate'] = GovernorateCities.displayNames[_selectedGovKey] ?? govApiName;
          _data['city']        = cityName;
          _data['address']     = _addressCtrl.text.trim();
          _pickedImage = null;
        });
        _snack('تم تحديث البيانات بنجاح ✅');
      } else {
        _snack(_errorMessage(resp.data) ?? 'فشل التحديث (${resp.statusCode})',
            err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _profileSaving = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // OTP — إرسال
  // ═══════════════════════════════════════════════════════════════
  Future<void> _sendOtp() async {
    setState(() => _otpSending = true);
    try {
      final token  = await _token();
      final userId = _data['id']?.toString() ?? '';
      if (token == null || userId.isEmpty) {
        _snack('بيانات المستخدم غير متاحة', err: true);
        return;
      }

      final resp = await _dio().post(
        '/api/Registeration/ConfirmationEmailType',
        queryParameters: {'TypeDTO.UserId': userId, 'TypeDTO.Type': 'otp'},
        options: Options(
          headers: {
            'accept': 'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      if (resp.statusCode == 200 && _isSuccess(resp.data)) {
        setState(() => _otpSent = true);
        _snack('تم إرسال رمز التحقق إلى بريدك ✅');
        _showOtpDialog();
      } else {
        _snack(_errorMessage(resp.data) ?? 'فشل إرسال OTP', err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _otpSending = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // OTP Dialog
  // ═══════════════════════════════════════════════════════════════
  void _showOtpDialog() {
    _otpCtrl.clear();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Column(children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: _p.withOpacity(.1), shape: BoxShape.circle),
                child: const Icon(Icons.mark_email_read_outlined,
                    color: _p, size: 32),
              ),
              const SizedBox(height: 10),
              Text('تأكيد البريد الإلكتروني',
                  style: GoogleFonts.cairo(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                'أدخل رمز OTP المُرسَل إلى بريدك',
                style:
                    GoogleFonts.cairo(fontSize: 13, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ]),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                style: GoogleFonts.cairo(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 12),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '------',
                  hintStyle: GoogleFonts.cairo(
                      fontSize: 28,
                      color: Colors.grey[300],
                      letterSpacing: 12),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _p, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _otpSending
                    ? null
                    : () async {
                        setS(() {});
                        await _sendOtp();
                        setS(() {});
                      },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text('إعادة إرسال الرمز',
                    style: GoogleFonts.cairo(fontSize: 13)),
              ),
            ]),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(
                        fontSize: 15, color: Colors.grey[600])),
              ),
              ElevatedButton(
                onPressed: _otpVerifying
                    ? null
                    : () async {
                        if (_otpCtrl.text.trim().length < 4) {
                          _snack('أدخل رمز OTP كاملاً', err: true);
                          return;
                        }
                        setS(() => _otpVerifying = true);
                        await _verifyOtp(ctx);
                        setS(() => _otpVerifying = false);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _p,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _otpVerifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text('تحقق',
                        style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // OTP — تحقق
  // ═══════════════════════════════════════════════════════════════
  Future<void> _verifyOtp(BuildContext dialogCtx) async {
    try {
      final token  = await _token();
      final userId = _data['id']?.toString() ?? '';

      final resp = await _dio().post(
        '/api/Registeration/VerifyEmailOTP',
        queryParameters: {'UserId': userId, 'Otp': _otpCtrl.text.trim()},
        options: Options(
          headers: {
            'accept': 'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      if (resp.statusCode == 200 && _isSuccess(resp.data)) {
        Navigator.pop(dialogCtx);
        _snack('تم التحقق من البريد ✅ جاري تحديث البيانات...');
        await _doUpdateProfile();
      } else {
        _snack(_errorMessage(resp.data) ?? 'رمز OTP غير صحيح', err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // CHANGE PASSWORD
  // ═══════════════════════════════════════════════════════════════
  Future<void> _changePassword() async {
    if (_oldPassCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) {
      _snack('من فضلك أدخل كل الحقول', err: true);
      return;
    }
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      _snack('كلمة المرور الجديدة وتأكيدها غير متطابقتين', err: true);
      return;
    }
    if (_newPassCtrl.text.length < 6) {
      _snack('كلمة المرور يجب أن تكون 6 أحرف على الأقل', err: true);
      return;
    }
    setState(() => _passSaving = true);
    try {
      final token = await _token();
      if (token == null) {
        _snack('يجب تسجيل الدخول أولاً', err: true);
        return;
      }

      final formData = FormData.fromMap({
        'PasswordDTO.OldPassword': _oldPassCtrl.text,
        'PasswordDTO.NewPassword': _newPassCtrl.text,
      });

      final resp = await _dio().put(
        '/api/Authentication/ChangePasssword',
        data: formData,
        options: Options(
          headers: {
            'accept': 'text/plain',
            'Content-Type': 'multipart/form-data',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      if (resp.statusCode == 200 && _isSuccess(resp.data)) {
        _snack('تم تغيير كلمة المرور بنجاح ✅');
        _oldPassCtrl.clear();
        _newPassCtrl.clear();
        _confirmPassCtrl.clear();
      } else {
        _snack(
            _errorMessage(resp.data) ??
                'فشل تغيير كلمة المرور (${resp.statusCode})',
            err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _passSaving = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // EDIT PRICE
  // ═══════════════════════════════════════════════════════════════
  Future<void> _savePrice() async {
    final price = int.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      _snack('أدخل سعراً صحيحاً', err: true);
      return;
    }
    final docId = _data['id']?.toString() ?? '';
    if (docId.isEmpty) {
      _snack('تعذر تحديد هوية الطبيب (docId)', err: true);
      return;
    }

    setState(() => _priceSaving = true);
    try {
      final token = await _token();
      if (token == null) {
        _snack('يجب تسجيل الدخول أولاً', err: true);
        return;
      }

      final resp = await _dio().put(
        '/api/Doctor/EditPrice',
        data: {'docId': docId, 'price': price},
        options: Options(
          headers: {
            'accept': 'text/plain',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      final ok = resp.statusCode == 200 &&
          (resp.data == true ||
              resp.data?.toString().toLowerCase() == 'true');
      if (ok) {
        setState(() => _data['price'] = price);
        _snack('تم تحديث السعر بنجاح ✅');
      } else {
        _snack(
            _errorMessage(resp.data) ??
                'فشل تحديث السعر (${resp.statusCode})',
            err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _priceSaving = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // EDIT LOCATION
  // ═══════════════════════════════════════════════════════════════
  Future<void> _saveLocation() async {
    final lat = double.tryParse(_latCtrl.text.trim());
    final lng = double.tryParse(_lngCtrl.text.trim());
    if (lat == null || lng == null) {
      _snack('أدخل قيماً صحيحة لخطوط الطول والعرض', err: true);
      return;
    }
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      _snack('قيم الموقع غير منطقية', err: true);
      return;
    }
    final docId = _data['id']?.toString() ?? '';
    if (docId.isEmpty) {
      _snack('تعذر تحديد هوية الطبيب (DoctorId)', err: true);
      return;
    }

    setState(() => _locationSaving = true);
    try {
      final token = await _token();
      if (token == null) {
        _snack('يجب تسجيل الدخول أولاً', err: true);
        return;
      }

      final resp = await _dio().put(
        '/api/Doctor/Update-location',
        queryParameters: {
          'DoctorId': docId,
          'Latitude': lat,
          'Longitude': lng,
        },
        options: Options(
          headers: {
            'accept': '*/*',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (!mounted) return;
      if (resp.statusCode == 200 && _isSuccess(resp.data)) {
        setState(() {
          _data['latitude']  = lat;
          _data['longitude'] = lng;
        });
        _snack('تم تحديث الموقع بنجاح ✅');
      } else {
        _snack(
            _errorMessage(resp.data) ??
                'فشل تحديث الموقع (${resp.statusCode})',
            err: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ في الاتصال', err: true);
    } finally {
      if (mounted) setState(() => _locationSaving = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // LOGOUT
  // ═══════════════════════════════════════════════════════════════
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.logout_rounded,
                  color: Colors.red.shade600, size: 22),
            ),
            const SizedBox(width: 10),
            Text('تسجيل الخروج',
                style: GoogleFonts.cairo(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          content: Text(
            'هل أنت متأكد من تسجيل الخروج؟',
            style: GoogleFonts.cairo(
                fontSize: 14, color: Colors.grey[700], height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('تراجع',
                  style: GoogleFonts.cairo(
                      fontSize: 15, color: Colors.grey[600])),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('خروج',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    setState(() => _loggingOut = true);
    try {
      final token  = await _token();
      final prefs  = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token') ?? '';

      if (token != null && refreshToken.isNotEmpty) {
        final formData = FormData.fromMap({'RefreshToken': refreshToken});
        await _dio().post(
          '/api/Authentication/LogOut',
          data: formData,
          options: Options(
            headers: {
              'accept': 'text/plain',
              'Content-Type': 'multipart/form-data',
              'Authorization': 'Bearer $token',
            },
            validateStatus: (s) => s != null && s < 600,
          ),
        );
      }

      await prefs.remove('auth_token');
      await prefs.remove('access_token');
      await prefs.remove('doctor_access_token');
      await prefs.remove('refresh_token');
      await prefs.remove('user_role');

      if (!mounted) return;

Navigator.of(context).pushAndRemoveUntil(
  MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
  (route) => false,
);
    } catch (e) {
      if (mounted) _snack('حدث خطأ أثناء تسجيل الخروج', err: true);
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // PICK IMAGE
  // ═══════════════════════════════════════════════════════════════
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final d      = _data;
    final imgUrl = d['img']?.toString() ?? '';
    final name   = d['fullName']?.toString() ?? '';

    final rawDegree = d['degree']?.toString().trim() ?? '';
    final showDegree = rawDegree.isNotEmpty &&
        _validDegrees.any((v) =>
            rawDegree.toLowerCase().contains(v.toLowerCase()));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        body: NestedScrollView(
          headerSliverBuilder: (_, __) => [
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              backgroundColor: _p,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white),
                onPressed: () => Navigator.pop(context, _data),
              ),
              actions: [
                if (_loggingOut)
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2)),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    tooltip: 'تسجيل الخروج',
                    onPressed: _logout,
                  ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF0047C3),
                        Color(0xFF0165FB),
                        Color(0xFF4D9FFF)
                      ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: _pickImage,
                          child: Stack(children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                                color: Colors.white.withOpacity(.2),
                                image: _pickedImage != null
                                    ? DecorationImage(
                                        image: FileImage(_pickedImage!),
                                        fit: BoxFit.cover)
                                    : (imgUrl.isNotEmpty
                                        ? DecorationImage(
                                            image: NetworkImage(imgUrl),
                                            fit: BoxFit.cover)
                                        : null),
                              ),
                              child: (_pickedImage == null && imgUrl.isEmpty)
                                  ? const Icon(Icons.person_rounded,
                                      size: 44, color: Colors.white70)
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.camera_alt_rounded,
                                    size: 14, color: _p),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        Text('د. $name',
                            style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        if (showDegree)
                          Text(rawDegree,
                              style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(.85))),
                        const SizedBox(height: 15),
                      ],
                    ),
                  ),
                ),
              ),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                labelStyle: GoogleFonts.cairo(
                    fontSize: 12, fontWeight: FontWeight.bold),
                unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                tabs: const [
                  Tab(text: 'البيانات الشخصية'),
                  Tab(text: 'كلمة المرور'),
                  Tab(text: 'الإعدادات'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _profileTab(d),
              _passwordTab(),
              _settingsTab(d),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 1: البيانات الشخصية
  // ═══════════════════════════════════════════════════════════════
  Widget _profileTab(Map<String, dynamic> d) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('معلومات الحساب'),
        _infoCard([
          _infoRow(Icons.badge_outlined, 'اسم المستخدم',
              d['userName']?.toString() ?? '—'),
          _infoRow(Icons.work_history_outlined, 'الخبرة',
              '${d['experence'] ?? '—'} سنوات'),
          _infoRow(
              Icons.phone_outlined, 'الهاتف', d['phone']?.toString() ?? '—'),
          _infoRow(Icons.cake_outlined, 'العمر', '${d['age'] ?? '—'} سنة'),
          _infoRow(
              Icons.wc_outlined,
              'الجنس',
              d['gender']?.toString() == 'male'
                  ? 'ذكر'
                  : d['gender']?.toString() == 'female'
                      ? 'أنثى'
                      : d['gender']?.toString() ?? '—'),
        ]),

        const SizedBox(height: 20),

        _sectionTitle('تعديل البيانات'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            _field(_nameCtrl, 'الاسم الكامل', Icons.person_outline_rounded),
            const SizedBox(height: 14),
            _field(_emailCtrl, 'البريد الإلكتروني', Icons.email_outlined,
                hint: 'سيطلب منك تأكيد البريد عند التغيير'),
            const SizedBox(height: 14),

            _buildGovDropdown(),
            const SizedBox(height: 14),

            _buildCityDropdown(),
            const SizedBox(height: 14),

            _field(_addressCtrl, 'العنوان', Icons.home_outlined),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _profileSaving || _otpSending ? null : _saveProfile,
                icon: _profileSaving || _otpSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_rounded,
                        color: Colors.white, size: 18),
                label: Text(
                  _profileSaving
                      ? 'جاري الحفظ...'
                      : _otpSending
                          ? 'جاري إرسال OTP...'
                          : 'حفظ التغييرات',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _p,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }

  // ── Governorate Dropdown ────────────────────────────────────
  Widget _buildGovDropdown() {
    final govEntries = GovernorateCities.displayNames.entries.toList()
      ..sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key)));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('المحافظة',
          style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151))),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _selectedGovKey != null
                ? _p.withOpacity(.4)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: ButtonTheme(
            alignedDropdown: true,
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedGovKey,
              hint: Row(children: [
                const Icon(Icons.map_outlined, color: Color(0xFF9CA3AF), size: 18),
                const SizedBox(width: 8),
                Text('اختر المحافظة',
                    style: GoogleFonts.cairo(
                        fontSize: 14, color: Colors.grey[400])),
              ]),
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFF6B7280)),
              borderRadius: BorderRadius.circular(12),
              style: GoogleFonts.cairo(
                  fontSize: 14, color: const Color(0xFF1F2937)),
              items: govEntries.map((e) {
                return DropdownMenuItem<String>(
                  value: e.key,
                  child: Row(children: [
                    const Icon(Icons.location_on_outlined,
                        color: _p, size: 16),
                    const SizedBox(width: 8),
                    Text(e.value, style: GoogleFonts.cairo(fontSize: 14)),
                  ]),
                );
              }).toList(),
              onChanged: (key) {
                setState(() {
                  _selectedGovKey = key;
                  _selectedCity   = null;
                });
              },
            ),
          ),
        ),
      ),
    ]);
  }

  // ── City Dropdown ────────────────────────────────────────────
  Widget _buildCityDropdown() {
    final cities = _selectedGovKey != null
        ? (GovernorateCities.data[_selectedGovKey] ?? <String>[])
        : <String>[];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('المدينة',
          style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151))),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
          color: _selectedGovKey == null
              ? _bg.withOpacity(.6)
              : _bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _selectedCity != null
                ? _p.withOpacity(.4)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: ButtonTheme(
            alignedDropdown: true,
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedCity,
              disabledHint: Row(children: [
                const Icon(Icons.location_city_outlined,
                    color: Color(0xFFD1D5DB), size: 18),
                const SizedBox(width: 8),
                Text('اختر المحافظة أولاً',
                    style: GoogleFonts.cairo(
                        fontSize: 14, color: Colors.grey[300])),
              ]),
              hint: Row(children: [
                const Icon(Icons.location_city_outlined,
                    color: Color(0xFF9CA3AF), size: 18),
                const SizedBox(width: 8),
                Text('اختر المدينة',
                    style: GoogleFonts.cairo(
                        fontSize: 14, color: Colors.grey[400])),
              ]),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _selectedGovKey == null
                    ? const Color(0xFFD1D5DB)
                    : const Color(0xFF6B7280),
              ),
              borderRadius: BorderRadius.circular(12),
              style: GoogleFonts.cairo(
                  fontSize: 14, color: const Color(0xFF1F2937)),
              items: cities.isEmpty
                  ? null
                  : cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Row(children: [
                          const Icon(Icons.apartment_outlined,
                              color: Color(0xFF6B7280), size: 15),
                          const SizedBox(width: 8),
                          Text(city, style: GoogleFonts.cairo(fontSize: 14)),
                        ]),
                      );
                    }).toList(),
              onChanged: cities.isEmpty
                  ? null
                  : (city) => setState(() => _selectedCity = city),
            ),
          ),
        ),
      ),
    ]);
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 2: كلمة المرور
  // ═══════════════════════════════════════════════════════════════
  Widget _passwordTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_p.withOpacity(.08), _p.withOpacity(.02)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('تغيير كلمة المرور',
                    style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1F2937))),
                const SizedBox(height: 4),
                Text(
                  'اختر كلمة مرور قوية تحتوي على أحرف وأرقام ورموز',
                  style: GoogleFonts.cairo(
                      fontSize: 12, color: Colors.grey[600], height: 1.5),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _p.withOpacity(.1),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.lock_outline_rounded, color: _p, size: 28),
            ),
          ]),
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            _passField(
              controller: _oldPassCtrl,
              label: 'كلمة المرور الحالية',
              show: _showOld,
              onToggle: () => setState(() => _showOld = !_showOld),
            ),
            const SizedBox(height: 14),
            _passField(
              controller: _newPassCtrl,
              label: 'كلمة المرور الجديدة',
              show: _showNew,
              onToggle: () => setState(() => _showNew = !_showNew),
            ),
            const SizedBox(height: 14),
            _passField(
              controller: _confirmPassCtrl,
              label: 'تأكيد كلمة المرور الجديدة',
              show: _showConfirm,
              onToggle: () => setState(() => _showConfirm = !_showConfirm),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _passSaving ? null : _changePassword,
                icon: _passSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.lock_reset_rounded,
                        color: Colors.white, size: 18),
                label: Text(
                  _passSaving ? 'جاري التغيير...' : 'تغيير كلمة المرور',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),

        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Column(children: [
            Row(children: [
              Icon(Icons.tips_and_updates_outlined,
                  color: Colors.amber.shade700, size: 18),
              const SizedBox(width: 8),
              Text('نصائح لكلمة مرور قوية',
                  style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade800)),
            ]),
            const SizedBox(height: 8),
            ...[
              '✅ استخدم 8 أحرف على الأقل',
              '✅ اجمع بين الأحرف الكبيرة والصغيرة',
              '✅ أضف أرقاماً ورموزاً مثل # @ !',
              '✅ لا تستخدم معلومات شخصية',
            ].map((t) => Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(t,
                        style: GoogleFonts.cairo(
                            fontSize: 12, color: Colors.amber.shade800)),
                  ),
                )),
          ]),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TAB 3: الإعدادات
  // ═══════════════════════════════════════════════════════════════
  Widget _settingsTab(Map<String, dynamic> d) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('سعر الكشف'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.payments_outlined,
                    color: Colors.green.shade600, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('تحديد سعر الكشف',
                      style: GoogleFonts.cairo(
                          fontSize: 14, fontWeight: FontWeight.bold)),
                  Text('السعر الحالي: ${d['price'] ?? 0} جنيه',
                      style: GoogleFonts.cairo(
                          fontSize: 12, color: Colors.grey[600])),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 22, fontWeight: FontWeight.bold, color: _p),
              decoration: InputDecoration(
                prefixText: 'EGP  ',
                prefixStyle:
                    GoogleFonts.cairo(fontSize: 14, color: Colors.grey[500]),
                filled: true,
                fillColor: _bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _p, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _priceSaving ? null : _savePrice,
                icon: _priceSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_rounded,
                        color: Colors.white, size: 18),
                label: Text(
                  _priceSaving ? 'جاري الحفظ...' : 'حفظ السعر',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),

        const SizedBox(height: 20),

        _sectionTitle('موقع العيادة'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.location_on_outlined,
                    color: Colors.orange.shade700, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('تحديث موقع العيادة',
                      style: GoogleFonts.cairo(
                          fontSize: 14, fontWeight: FontWeight.bold)),
                  Text('يُستخدم لإظهار عيادتك على الخريطة للمرضى',
                      style: GoogleFonts.cairo(
                          fontSize: 11, color: Colors.grey[600])),
                ]),
              ),
            ]),

            const SizedBox(height: 14),

            Row(children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _gettingLocation ? null : _getCurrentLocation,
                  icon: _gettingLocation
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.my_location_rounded,
                          color: Colors.white, size: 16),
                  label: Text(
                    _gettingLocation ? 'جاري التحديد...' : 'موقعي الحالي',
                    style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _p,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openGoogleMaps,
                  icon: const Icon(Icons.map_rounded,
                      color: Colors.orange, size: 16),
                  label: Text(
                    'اختر على الخريطة',
                    style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.orange.shade400),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ]),

            const SizedBox(height: 12),

            Row(children: [
              Expanded(
                  child: _miniField(
                      ctrl: _latCtrl, label: 'خط العرض (Latitude)')),
              const SizedBox(width: 10),
              Expanded(
                  child: _miniField(
                      ctrl: _lngCtrl, label: 'خط الطول (Longitude)')),
            ]),

            const SizedBox(height: 10),

            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                Icon(Icons.info_outline_rounded,
                    color: Colors.blue.shade600, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يمكنك استخدام GPS لتحديد موقعك تلقائياً، أو فتح الخريطة لاختيار موقع العيادة بدقة',
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: Colors.blue.shade700, height: 1.4),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _locationSaving ? null : _saveLocation,
                icon: _locationSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_alt_rounded,
                        color: Colors.white, size: 18),
                label: Text(
                  _locationSaving ? 'جاري الحفظ...' : 'حفظ الموقع',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),

        const SizedBox(height: 20),

        _sectionTitle('معلومات الحساب'),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(children: [
            _settingsTile(
              icon: Icons.email_outlined,
              iconColor: _p,
              title: 'البريد الإلكتروني',
              subtitle: d['email']?.toString() ?? '—',
            ),
            _divider(),
            _settingsTile(
              icon: Icons.location_on_outlined,
              iconColor: Colors.orange,
              title: 'الموقع',
              subtitle: '${d['governorate'] ?? ''} - ${d['city'] ?? ''}',
            ),
          ]),
        ),

        const SizedBox(height: 20),

        _sectionTitle('الحساب'),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: _settingsTile(
            icon: Icons.logout_rounded,
            iconColor: Colors.red.shade600,
            title: 'تسجيل الخروج',
            subtitle: 'الخروج من حسابك الحالي',
            trailing: Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey[400]),
            onTap: _logout,
            titleColor: Colors.red.shade600,
          ),
        ),

        const SizedBox(height: 80),
      ]),
    );
  }

  // ── Small Widgets ────────────────────────────────────────────
  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t,
            style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1F2937))),
      );

  Widget _infoCard(List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        ),
        child: Column(children: children),
      );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _p.withOpacity(.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: _p),
          ),
          const SizedBox(width: 10),
          Text(label,
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey[600])),
          const Spacer(),
          Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937))),
        ]),
      );

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    String? hint,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          style: GoogleFonts.cairo(fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _p, size: 18),
            hintText: hint,
            hintStyle:
                GoogleFonts.cairo(fontSize: 11, color: Colors.grey[400]),
            filled: true,
            fillColor: _bg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _p, width: 2),
            ),
          ),
        ),
      ]);

  Widget _miniField({
    required TextEditingController ctrl,
    required String label,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(
              decimal: true, signed: true),
          style: GoogleFonts.cairo(fontSize: 13),
          decoration: InputDecoration(
            filled: true,
            fillColor: _bg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Colors.orange, width: 2),
            ),
          ),
        ),
      ]);

  Widget _passField({
    required TextEditingController controller,
    required String label,
    required bool show,
    required VoidCallback onToggle,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151))),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: !show,
          style: GoogleFonts.cairo(fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline_rounded,
                color: Color(0xFF7C3AED), size: 18),
            suffixIcon: IconButton(
              icon: Icon(
                show
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: Colors.grey[400],
                size: 18,
              ),
              onPressed: onToggle,
            ),
            filled: true,
            fillColor: _bg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Color(0xFF7C3AED), width: 2),
            ),
          ),
        ),
      ]);

  Widget _settingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
  }) =>
      ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(title,
            style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: titleColor ?? const Color(0xFF1F2937))),
        subtitle: Text(subtitle,
            style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[500])),
        trailing: trailing ??
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey[300]),
      );

  Widget _divider() => const Divider(
      height: 1, thickness: 1, color: Color(0xFFF3F4F6), indent: 16);
}