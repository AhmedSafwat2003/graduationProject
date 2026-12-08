// lib/features/pharmacy/PharmacyAuthentication/pharmacy_register_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/governorate_cities.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_email_verification_page.dart';
import 'package:image_picker/image_picker.dart';

class PharmacyRegisterPage extends StatefulWidget {
  const PharmacyRegisterPage({super.key});

  @override
  State<PharmacyRegisterPage> createState() => _PharmacyRegisterPageState();
}

class _PharmacyRegisterPageState extends State<PharmacyRegisterPage>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl            = TextEditingController();
  final _emailCtrl           = TextEditingController();
  final _phoneCtrl           = TextEditingController();
  final _addressCtrl         = TextEditingController();
  final _licenseCtrl         = TextEditingController();
  final _passwordCtrl        = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  String?   _selectedGender;
  String?   _selectedGovernorate;
  String?   _selectedCity;
  List<String> _availableCities = [];
  DateTime? _selectedBirthDate;
  File?     _profileImage;

  bool _isPasswordVisible        = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading                = false;

  double? _latitude;
  double? _longitude;
  bool    _isLocationLoading    = false;
  String? _locationStatus;
  bool    _locationNeedsSettings = false;

  final _picker = ImagePicker();

  static const Color _primary = Color(0xFF0165FB);

  final List<Map<String, String>> _governorates = [
    {'ar': 'القاهرة',       'en': 'Cairo'},
    {'ar': 'الإسكندرية',    'en': 'Alexandria'},
    {'ar': 'الجيزة',        'en': 'Giza'},
    {'ar': 'الإسماعيلية',   'en': 'Ismailia'},
    {'ar': 'بورسعيد',       'en': 'PortSaid'},
    {'ar': 'السويس',        'en': 'Suez'},
    {'ar': 'الدقهلية',      'en': 'Dakahlia'},
    {'ar': 'الشرقية',       'en': 'Sharqia'},
    {'ar': 'القليوبية',     'en': 'Qalyubia'},
    {'ar': 'كفر الشيخ',     'en': 'KafrElSheikh'},
    {'ar': 'الغربية',       'en': 'Gharbia'},
    {'ar': 'المنوفية',      'en': 'Monufia'},
    {'ar': 'البحيرة',       'en': 'Beheira'},
    {'ar': 'دمياط',         'en': 'Damietta'},
    {'ar': 'الفيوم',        'en': 'Faiyum'},
    {'ar': 'بني سويف',      'en': 'BeniSuef'},
    {'ar': 'المنيا',        'en': 'Minya'},
    {'ar': 'أسيوط',         'en': 'Asyut'},
    {'ar': 'سوهاج',         'en': 'Sohag'},
    {'ar': 'قنا',           'en': 'Qena'},
    {'ar': 'الأقصر',        'en': 'Luxor'},
    {'ar': 'أسوان',         'en': 'Aswan'},
    {'ar': 'البحر الأحمر',  'en': 'RedSea'},
    {'ar': 'الوادي الجديد', 'en': 'NewValley'},
    {'ar': 'مطروح',         'en': 'Matrouh'},
    {'ar': 'شمال سيناء',    'en': 'NorthSinai'},
    {'ar': 'جنوب سيناء',    'en': 'SouthSinai'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestLocationPermissionAndGet();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _licenseCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      if (!_isLocationLoading && mounted) {
        await _requestLocationPermissionAndGet();
      }
    }
  }

  Future<void> _requestLocationPermissionAndGet() async {
    if (!mounted) return;
    setState(() {
      _isLocationLoading     = true;
      _locationNeedsSettings = false;
      _locationStatus        = 'جاري الحصول على الموقع...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isLocationLoading     = false;
            _locationNeedsSettings = true;
            _locationStatus        = '⚠️ شغّل خدمة الموقع (GPS) لتحديد موقع الصيدلية';
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy:  LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
        if (mounted) {
          setState(() {
            _latitude          = position.latitude;
            _longitude         = position.longitude;
            _isLocationLoading = false;
            _locationStatus    = '✅ تم الحصول على الموقع';
          });
          await PharmacyAuthenticationApiService.savePharmacyLocation(_latitude!, _longitude!);
        }
      } else if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _isLocationLoading     = false;
            _locationNeedsSettings = true;
            _locationStatus        = '⚠️ الموقع مرفوض بشكل دائم — السماح به من الإعدادات';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLocationLoading = false;
            _locationStatus    = '❌ تم رفض إذن الموقع';
          });
        }
      }
    } catch (e) {
      print('❌ Error getting location: $e');
      if (mounted) {
        setState(() {
          _isLocationLoading = false;
          _locationStatus    = '❌ خطأ في الحصول على الموقع';
        });
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? img =
          await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (img != null) setState(() => _profileImage = File(img.path));
    } catch (_) {
      _showError('حدث خطأ في اختيار الصورة');
    }
  }

  Future<void> _selectBirthDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: DateTime(1990),
      firstDate:   DateTime(1950),
      lastDate:    DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedBirthDate = picked);
  }

  void _goToVerification(String userId) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PharmacyEmailVerificationPage(
          userId: userId,
          email:  _emailCtrl.text.trim(),
        ),
      ),
    );
  }

  // ✅ استخراج userId بدون تحقق UUID صارم
  String? _extractUserId(Map<String, dynamic> result) {
    String? clean(dynamic v) {
      if (v == null) return null;
      final s = v.toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return null;
      return s;
    }

    // 1. مباشرة من result['userId']
    final direct = clean(result['userId']);
    if (direct != null) {
      print('✅ userId found at root level: $direct');
      return direct;
    }

    final data = result['data'];

    // 2. data نفسها string
    if (data is String) {
      final s = clean(data);
      if (s != null) {
        print('✅ userId found as string data: $s');
        return s;
      }
    }

    // 3. data هي Map
    if (data is Map) {
  const keys = ['data', 'userId', 'UserId', 'user_id', 'UserID', 'id', 'Id', 'obj'];
        for (final k in keys) {
        final v = clean(data[k]);
        if (v != null) {
          print('✅ userId found in data.$k: $v');
          return v;
        }
      }
    }

    print('❌ Failed to extract valid userId. result: $result');
    return null;
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGender == null) {
      _showError('يرجى اختيار الجنس');
      return;
    }
    if (_selectedGovernorate == null) {
      _showError('يرجى اختيار المحافظة');
      return;
    }
    if (_selectedCity == null) {
      _showError('يرجى اختيار المدينة');
      return;
    }
    if (_selectedBirthDate == null) {
      _showError('يرجى اختيار تاريخ الميلاد');
      return;
    }
    if (_latitude == null || _longitude == null) {
      _showError('يرجى السماح بالموقع لتتمكن من التسجيل');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final birthDate =
          '${_selectedBirthDate!.year}'
          '-${_selectedBirthDate!.month.toString().padLeft(2, '0')}'
          '-${_selectedBirthDate!.day.toString().padLeft(2, '0')}';

      final governorateEn = _governorates.firstWhere(
        (g) => g['ar'] == _selectedGovernorate,
        orElse: () => {'en': _selectedGovernorate!},
      )['en']!;

      final genderEn = _selectedGender == 'ذكر' ? 'male' : 'female';

      final result = await PharmacyAuthenticationApiService.registerPharmacy(
        name:            _nameCtrl.text.trim(),
        email:           _emailCtrl.text.trim(),
        phoneNumber:     _phoneCtrl.text.trim(),
        address:         _addressCtrl.text.trim(),
        city:            _selectedCity!,
        governorate:     governorateEn,
        gender:          genderEn,
        birthDate:       birthDate,
        pharmacyLicense: _licenseCtrl.text.trim(),
        profileImage:    _profileImage,
        password:        _passwordCtrl.text,
        confirmPassword: _confirmPasswordCtrl.text,
        latitude:        _latitude,
        longitude:       _longitude,
      );

      if (!mounted) return;

      print('╔══════════════════════════════════════════╗');
      print('║         REGISTER RESULT DEBUG            ║');
      print('╠══════════════════════════════════════════╣');
      print('║ success   : ${result['success']}');
      print('║ message   : ${result['message']}');
      print('║ latitude  : $_latitude');
      print('║ longitude : $_longitude');
      print('║ data      : ${result['data']}');
      print('╚══════════════════════════════════════════╝');

      if (result['success'] != true) {
        _showError(result['message'] ?? 'فشل إنشاء الحساب');
        return;
      }

      // ✅ استخراج userId
      final userId = _extractUserId(result);

      if (userId == null || userId.isEmpty) {
        print('❌ CRITICAL: userId extraction failed!');
        print('   result keys : ${result.keys}');
        print('   result[data]: ${result['data']}');
        _showError('فشل في استخراج معرف الحساب. يرجى المحاولة مجدداً.');
        return;
      }

      print('✅ userId successfully extracted: $userId');
      _goToVerification(userId);

    } catch (e) {
      print('❌ Register Error: $e');
      if (mounted) _showError('حدث خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(message, style: GoogleFonts.cairo()),
      backgroundColor: Colors.red,
      duration:        const Duration(seconds: 4),
    ));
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
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 30),
            child: Column(
              children: [
                const SizedBox(height: 20),

                SizedBox(
                  height: 80, width: 80,
                  child: Image.asset(
                      'images/Red Simple Medical Health Logo.png'),
                ),
                const SizedBox(height: 15),

                Text('تسجيل صيدلية جديدة',
                    style: GoogleFonts.cairo(
                        fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),

                // ── بطاقة الموقع ─────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 15, vertical: 12),
                  margin: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: _isLocationLoading
                        ? Colors.blue.shade50
                        : (_latitude != null
                            ? Colors.green.shade50
                            : Colors.orange.shade50),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isLocationLoading
                          ? Colors.blue.shade300
                          : (_latitude != null
                              ? Colors.green.shade300
                              : Colors.orange.shade300),
                    ),
                  ),
                  child: Column(children: [
                    Row(children: [
                      if (_isLocationLoading)
                        const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.blue),
                          ),
                        )
                      else
                        Icon(
                          _latitude != null
                              ? Icons.location_on
                              : Icons.location_off,
                          color: _latitude != null
                              ? Colors.green
                              : Colors.orange,
                          size: 20,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _locationStatus ?? 'جاري تحديد الموقع...',
                          style: GoogleFonts.cairo(
                            fontSize:   13,
                            fontWeight: FontWeight.w500,
                            color: _isLocationLoading
                                ? Colors.blue.shade800
                                : (_latitude != null
                                    ? Colors.green.shade800
                                    : Colors.orange.shade800),
                          ),
                        ),
                      ),
                    ]),
                    if (!_isLocationLoading && _latitude == null) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            if (_locationNeedsSettings) {
                              await Geolocator.openAppSettings();
                            } else {
                              await _requestLocationPermissionAndGet();
                            }
                          },
                          icon:  const Icon(Icons.refresh, size: 18),
                          label: Text(
                            _locationNeedsSettings
                                ? 'فتح الإعدادات'
                                : 'إعادة المحاولة',
                            style: GoogleFonts.cairo(fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 25),

                // ── صورة الصيدلية ─────────────────────────────────
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 120, height: 120,
                    decoration: BoxDecoration(
                      shape:  BoxShape.circle,
                      color:  Colors.grey.shade200,
                      border: Border.all(color: _primary, width: 2),
                    ),
                    child: _profileImage != null
                        ? ClipOval(
                            child: Image.file(_profileImage!,
                                fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.camera_alt,
                                  size: 40, color: Colors.grey),
                              const SizedBox(height: 5),
                              Text('صورة الصيدلية',
                                  style: GoogleFonts.cairo(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 25),

                // ── الحقول ────────────────────────────────────────
                _field(label: 'اسم الصيدلية', labelRight: 255,
                  child: _input(
                    ctrl:      _nameCtrl,
                    hint:      'صيدلية النور',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'اسم الصيدلية مطلوب'
                        : null,
                  )),

                _field(label: 'البريد الإلكتروني', labelRight: 250,
                  child: _input(
                    ctrl:     _emailCtrl,
                    hint:     'pharmacy@example.com',
                    keyboard: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                        return 'البريد الإلكتروني غير صحيح';
                      return null;
                    },
                  )),

                _field(label: 'رقم الهاتف', labelRight: 280,
                  child: _input(
                    ctrl:     _phoneCtrl,
                    hint:     '01000000000',
                    keyboard: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'رقم الهاتف مطلوب';
                      if (v.length < 10) return 'رقم الهاتف غير صحيح';
                      return null;
                    },
                  )),

                _field(label: 'العنوان', labelRight: 300,
                  child: _input(
                    ctrl:      _addressCtrl,
                    hint:      'شارع - رقم المبنى - المنطقة',
                    maxLines:  2,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'العنوان مطلوب' : null,
                  )),

                // ── المحافظة ──────────────────────────────────────
                _field(label: 'المحافظة', labelRight: 280,
                  child: _dropdown(
                    value:    _selectedGovernorate,
                    hint:     'اختر المحافظة',
                    items:    _governorates.map((g) => g['ar']!).toList(),
                    onChanged: (v) => setState(() {
                      _selectedGovernorate = v;
                      _selectedCity        = null;
                      _availableCities     =
                          GovernorateCities.citiesFor(v);
                    }),
                  )),

                // ── المدينة (تتغير حسب المحافظة) ─────────────────
                _field(label: 'المدينة', labelRight: 300,
                  child: _dropdown(
                    value: _selectedCity,
                    hint:  _selectedGovernorate == null
                        ? 'اختر المحافظة أولاً'
                        : 'اختر المدينة',
                    items: _availableCities,
                    onChanged: _selectedGovernorate == null
                        ? null
                        : (v) => setState(() => _selectedCity = v),
                  )),

                // ── الجنس ─────────────────────────────────────────
                _field(label: 'الجنس', labelRight: 310,
                  child: _dropdown(
                    value:    _selectedGender,
                    hint:     'اختر الجنس',
                    items:    const ['ذكر', 'أنثى'],
                    onChanged: (v) => setState(() => _selectedGender = v),
                  )),

                // ── تاريخ الميلاد ─────────────────────────────────
                _field(label: 'تاريخ الميلاد', labelRight: 260,
                  child: _dateField(
                    value: _selectedBirthDate,
                    hint:  'اختر تاريخ الميلاد',
                    onTap: _selectBirthDate,
                  )),

                // ── رخصة الصيدلية ─────────────────────────────────
                _field(label: 'رقم رخصة الصيدلية', labelRight: 220,
                  child: _input(
                    ctrl:      _licenseCtrl,
                    hint:      'PH123456',
                    validator: (v) => v == null || v.isEmpty
                        ? 'رقم رخصة الصيدلية مطلوب'
                        : null,
                  )),

                // ── كلمة السر ─────────────────────────────────────
                _field(label: 'كلمة السر', labelRight: 280,
                  child: _input(
                    ctrl:    _passwordCtrl,
                    hint:    '•••••••••',
                    obscure: !_isPasswordVisible,
                    suffix: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () => setState(
                          () => _isPasswordVisible = !_isPasswordVisible),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                      if (v.length < 6)
                        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
                      if (!RegExp(r'[^a-zA-Z0-9]').hasMatch(v))
                        return 'يجب أن تحتوي على رمز خاص مثل: @، !، #، \$';
                      return null;
                    },
                  )),

                // ── تأكيد كلمة السر ───────────────────────────────
                _field(label: 'تأكيد كلمة السر', labelRight: 240,
                  child: _input(
                    ctrl:    _confirmPasswordCtrl,
                    hint:    '•••••••••',
                    obscure: !_isConfirmPasswordVisible,
                    suffix: IconButton(
                      icon: Icon(
                        _isConfirmPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () => setState(() =>
                          _isConfirmPasswordVisible =
                              !_isConfirmPasswordVisible),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty)
                        return 'تأكيد كلمة السر مطلوب';
                      if (v != _passwordCtrl.text)
                        return 'كلمة السر غير متطابقة';
                      return null;
                    },
                  )),

                const SizedBox(height: 10),

                // ── زر التسجيل ────────────────────────────────────
                Center(
                  child: SizedBox(
                    height: 60, width: 380,
                    child: ElevatedButton(
                      onPressed:
                          (_isLoading || _latitude == null) ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 25, width: 25,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 3))
                          : Text('تسجيل الصيدلية',
                              style: GoogleFonts.cairo(
                                  fontSize:   21,
                                  fontWeight: FontWeight.bold,
                                  color:      Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ─────────────────────────────────────────────────────────

  Widget _field({
    required String label,
    required double labelRight,
    required Widget child,
  }) {
    return Column(children: [
      const SizedBox(height: 15),
      Container(
        padding: EdgeInsets.only(right: labelRight),
        child: Text(label,
            style: GoogleFonts.cairo(
                fontSize: 15, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 10),
      child,
    ]);
  }

  Widget _input({
    required TextEditingController ctrl,
    required String                hint,
    bool                           obscure   = false,
    TextInputType                  keyboard  = TextInputType.text,
    String? Function(String?)?     validator,
    Widget?                        suffix,
    int                            maxLines  = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextFormField(
        controller:   ctrl,
        obscureText:  obscure,
        keyboardType: keyboard,
        maxLines:     maxLines,
        validator:    validator,
        decoration: InputDecoration(
          hintText:        hint,
          hintStyle:       GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding:  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:          true,
          fillColor:       Colors.grey.shade100,
          suffixIcon:      suffix,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: _primary, width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Colors.red, width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _dropdown({
    required String?                  value,
    required String                   hint,
    required List<String>             items,
    required void Function(String?)? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: DropdownButtonFormField<String>(
        value:       value,
        onChanged:   onChanged,
        isExpanded:  true,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:         true,
          fillColor:      onChanged == null
              ? Colors.grey.shade200   // مظلل لما تكون معطّلة
              : Colors.grey.shade100,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: Colors.grey.shade300),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: _primary, width: 1.4),
          ),
        ),
        items: items
            .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, style: GoogleFonts.cairo(fontSize: 16)),
                ))
            .toList(),
      ),
    );
  }

  Widget _dateField({
    required DateTime?  value,
    required String     hint,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color:        Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border:       Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value != null
                    ? '${value.day.toString().padLeft(2, '0')}/'
                      '${value.month.toString().padLeft(2, '0')}/'
                      '${value.year}'
                    : hint,
                style: GoogleFonts.cairo(
                    fontSize: 16,
                    color: value != null ? Colors.black : Colors.grey),
              ),
              const Icon(Icons.calendar_today, color: _primary),
            ],
          ),
        ),
      ),
    );
  }
}