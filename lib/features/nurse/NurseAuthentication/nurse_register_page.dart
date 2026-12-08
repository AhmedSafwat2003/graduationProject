// lib/features/nurse/NurseAuthentication/nurse_register_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_api_service.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_email_verification.dart';
import 'package:image_picker/image_picker.dart';

// ── قاموس المحافظات والمدن ───────────────────────────────────────────────────
const Map<String, List<String>> _governorateCities = {
  'القاهرة': [
    'القاهرة', 'مدينة نصر', 'حلوان', 'مصر الجديدة', 'شبرا',
    'المعادي', 'عين شمس', 'المطرية', 'الزيتون', 'التجمع الخامس',
    'الرحاب', 'مدينتي', 'القاهرة الجديدة', 'السلام', 'المرج',
    'بدر', 'الأميرية', 'الوايلي', 'روض الفرج', 'شبرا مصر',
    'الزاوية الحمراء', 'الخليفة', 'الدرب الأحمر',
  ],
  'الجيزة': [
    'الجيزة', 'الهرم', '6 أكتوبر', 'الشيخ زايد', 'العمرانية',
    'فيصل', 'بولاق الدكرور', 'الدقي', 'المهندسين', 'الوراق',
    'كرداسة', 'أبو النمرس', 'الحوامدية', 'البدرشين', 'العياط',
    'أطفيح', 'الصف', 'المنيب', 'إمبابة', 'أوسيم',
  ],
  'الإسكندرية': [
    'الإسكندرية', 'سيدي جابر', 'المنتزه', 'العجمي', 'محرم بك',
    'باب شرق', 'العامرية', 'برج العرب', 'المعموره', 'الرمل',
    'لوران', 'كليوباترا', 'سيدي بشر', 'أبو قير', 'الدخيلة',
    'الورديان', 'المكس', 'سموحة', 'ميامي', 'سبورتنج',
  ],
  'القليوبية': [
    'بنها', 'قليوب', 'شبرا الخيمة', 'القناطر الخيرية', 'طوخ',
    'الخانكة', 'كفر شكر', 'الخصوص', 'أبو زعبل', 'قها', 'العبور',
  ],
  'البحيرة': [
    'دمنهور', 'كفر الدوار', 'رشيد', 'إيتاي البارود', 'أبو حمص',
    'الدلنجات', 'شبراخيت', 'أبو المطامير', 'المحمودية', 'الرحمانية',
    'حوش عيسى', 'كوم حمادة', 'وادي النطرون', 'النوبارية',
  ],
  'الغربية': [
    'طنطا', 'المحلة الكبرى', 'زفتى', 'السنطة', 'قطور',
    'بسيون', 'سمنود', 'كفر الزيات', 'الباجور',
  ],
  'المنوفية': [
    'شبين الكوم', 'مينوف', 'أشمون', 'مدينة السادات', 'قويسنا',
    'بركة السبع', 'تلا', 'الباجور', 'الشهداء', 'سرس الليان',
  ],
  'الشرقية': [
    'الزقازيق', 'العاشر من رمضان', 'بلبيس', 'منيا القمح', 'أبو كبير',
    'فاقوس', 'ديرب نجم', 'كفر صقر', 'أبو حماد', 'القنايات',
    'صان الحجر', 'ههيا', 'أولاد صقر',
  ],
  'كفر الشيخ': [
    'كفر الشيخ', 'دسوق', 'فوه', 'بلطيم', 'المطرية', 'سيدي سالم',
    'الحامول', 'الرياض', 'مطوبس', 'قلين', 'برج البرلس',
  ],
  'دمياط': [
    'دمياط', 'رأس البر', 'فارسكور', 'الزرقا', 'كفر سعد',
    'عزبة البرج', 'السرو', 'الروضة', 'كفر البطيخ',
  ],
  'الدقهلية': [
    'المنصورة', 'طلخا', 'ميت غمر', 'أجا', 'المنزلة', 'السنبلاوين',
    'دكرنس', 'بلقاس', 'شربين', 'منية النصر', 'نبروه', 'بني عبيد',
  ],
  'الفيوم': [
    'الفيوم', 'سنورس', 'إطسا', 'يوسف الصديق', 'طامية', 'أبشواي',
  ],
  'بني سويف': [
    'بني سويف', 'ناصر', 'إهناسيا', 'ببا', 'الفشن', 'سمسطا', 'الواسطى',
  ],
  'المنيا': [
    'المنيا', 'ملوي', 'سمالوط', 'بني مزار', 'مغاغة',
    'أبو قرقاص', 'العدوة', 'دير مواس', 'المنيا الجديدة',
  ],
  'أسيوط': [
    'أسيوط', 'ديروط', 'منفلوط', 'القوصية', 'أبنوب',
    'أبو تيج', 'الغنايم', 'ساحل سليم', 'البداري', 'صدفا',
  ],
  'سوهاج': [
    'سوهاج', 'أخميم', 'جرجا', 'دار السلام', 'المراغة',
    'طما', 'طهطا', 'البلينا', 'المنشاه', 'ساقلتة', 'جهينة',
  ],
  'قنا': [
    'قنا', 'نجع حمادي', 'قوص', 'دشنا', 'أبو تشت',
    'فرشوط', 'الوقف', 'قفط', 'نقادة',
  ],
  'أسوان': [
    'أسوان', 'كوم أمبو', 'إدفو', 'نصر النوبة', 'دراو', 'أبو سمبل',
  ],
  'الأقصر': [
    'الأقصر', 'إسنا', 'أرمنت', 'الطود', 'القرنة', 'البياضية',
  ],
  'البحر الأحمر': [
    'الغردقة', 'سفاجا', 'القصير', 'مرسى علم', 'رأس غارب', 'الشلاتين',
  ],
  'جنوب سيناء': [
    'شرم الشيخ', 'دهب', 'طابا', 'نويبع', 'سانت كاترين',
    'رأس سدر', 'أبو رديس', 'أبو زنيمة',
  ],
  'شمال سيناء': [
    'العريش', 'رفح', 'بئر العبد', 'الشيخ زويد', 'نخل', 'حسنة',
  ],
  'مطروح': [
    'مرسى مطروح', 'سيوة', 'سيدي براني', 'الضبعة', 'السلوم', 'العلمين',
  ],
  'الوادي الجديد': [
    'الخارجة', 'الداخلة', 'الفرافرة', 'بريس', 'موط',
  ],
  'بورسعيد': [
    'بورسعيد', 'بورفؤاد', 'الزهور', 'الشرق', 'الغرب',
  ],
  'السويس': [
    'السويس', 'الجناين', 'عتاقة', 'الأربعين', 'فيصل', 'عين السخنة',
  ],
  'الإسماعيلية': [
    'الإسماعيلية', 'فايد', 'القنطرة', 'أبو صوير',
    'التل الكبير', 'القنطرة غرب', 'القصاصين',
  ],
};

const Map<String, String> _governorateEnMap = {
  'القاهرة':       'Cairo',
  'الإسكندرية':    'Alexandria',
  'الجيزة':        'Giza',
  'الإسماعيلية':   'Ismailia',
  'بورسعيد':       'PortSaid',
  'السويس':        'Suez',
  'الدقهلية':      'Dakahlia',
  'الشرقية':       'Sharqia',
  'القليوبية':     'Qalyubia',
  'كفر الشيخ':     'KafrElSheikh',
  'الغربية':       'Gharbia',
  'المنوفية':      'Monufia',
  'البحيرة':       'Beheira',
  'دمياط':         'Damietta',
  'الفيوم':        'Fayoum',
  'بني سويف':      'BeniSuef',
  'المنيا':        'Minya',
  'أسيوط':         'Assiut',
  'سوهاج':         'Sohag',
  'قنا':           'Qena',
  'الأقصر':        'Luxor',
  'أسوان':         'Aswan',
  'البحر الأحمر':  'RedSea',
  'الوادي الجديد': 'NewValley',
  'مطروح':         'Matrouh',
  'شمال سيناء':    'NorthSinai',
  'جنوب سيناء':    'SouthSinai',
};

class NurseRegisterPage extends StatefulWidget {
  const NurseRegisterPage({super.key});

  @override
  State<NurseRegisterPage> createState() => _NurseRegisterPageState();
}

class _NurseRegisterPageState extends State<NurseRegisterPage> {
  static const Color _primary = Color(0xFF0165FB);

  final _formKey = GlobalKey<FormState>();

  final _fNameController           = TextEditingController();
  final _mNameController           = TextEditingController();
  final _lNameController           = TextEditingController();
  final _ssnController             = TextEditingController();
  final _userNameController        = TextEditingController();
  final _emailController           = TextEditingController();
  final _addressController         = TextEditingController();
  final _phoneController           = TextEditingController();
  final _experienceController      = TextEditingController();
  final _degreeController          = TextEditingController();
  final _pricePerDayController     = TextEditingController();
  final _passwordController        = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _workAtController          = TextEditingController();

  String?   _selectedGender;
  String?   _selectedGovernorate;
  String?   _selectedCity;
  List<String> _availableCities = [];

  DateTime? _selectedBirthDate;
  String?   _selectedSpecialty;

  File? _profileImage;
  File? _certificationImage;
  File? _credentialsImage;

  bool _isPasswordVisible        = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading                = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _fNameController.dispose();
    _mNameController.dispose();
    _lNameController.dispose();
    _ssnController.dispose();
    _userNameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    _degreeController.dispose();
    _pricePerDayController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _workAtController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(String imageType) async {
    try {
      final XFile? image =
          await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (image != null) {
        setState(() {
          if (imageType == 'profile')       _profileImage       = File(image.path);
          if (imageType == 'certification') _certificationImage = File(image.path);
          if (imageType == 'credentials')   _credentialsImage   = File(image.path);
        });
      }
    } catch (e) {
      _showError('حدث خطأ في اختيار الصورة');
    }
  }

  Future<void> _selectBirthDate() async {
    final DateTime? picked = await showDatePicker(
      context:     context,
      initialDate: DateTime(1990),
      firstDate:   DateTime(1950),
      lastDate:    DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: _primary)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedBirthDate = picked);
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
    if (_selectedSpecialty == null) {
      _showError('يرجى اختيار التخصص');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await NurseApiService.registerNurse(
        fName:              _fNameController.text.trim(),
        mName:              _mNameController.text.trim(),
        lName:              _lNameController.text.trim(),
        ssn:                _ssnController.text.trim(),
        userName:           _userNameController.text.trim(),
        email:              _emailController.text.trim(),
        gender:             _selectedGender == 'ذكر' ? 'male' : 'female',
        birthDate:
            '${_selectedBirthDate!.month}-${_selectedBirthDate!.day}-${_selectedBirthDate!.year}',
        governorate:        _governorateEnMap[_selectedGovernorate!] ?? 'Cairo',
        city:               _selectedCity!,
        addressInDetails:   _addressController.text.trim(),
        phone:              _phoneController.text.trim(),
        experence:          _experienceController.text.trim(),
        degree:             _degreeController.text.trim(),
        certificationImage: _certificationImage,
        credentialsImage:   _credentialsImage,
        pricePerHours:      double.parse(_pricePerDayController.text.trim()),
        password:           _passwordController.text,
        confirmPassword:    _confirmPasswordController.text,
        workAt:             _workAtController.text.trim(),
        nurseSpecialty:     _selectedSpecialty!,
        profileImage:       _profileImage,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final userId = result['data']?.toString();
        if (userId == null || userId.isEmpty) {
          _showError('تم إنشاء الحساب ولكن لم يتم استلام User ID');
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('تم إنشاء الحساب! يرجى تأكيد بريدك الإلكتروني',
              style: GoogleFonts.cairo()),
          backgroundColor: Colors.green,
        ));
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => NurseEmailVerificationPage(
                userId: userId,
                email:  _emailController.text.trim(),
              ),
            ),
          );
        }
      } else {
        _showError(result['message'] ?? 'حدث خطأ في التسجيل');
      }
    } catch (e) {
      if (mounted) _showError('حدث خطأ غير متوقع');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(message, style: GoogleFonts.cairo()),
      backgroundColor: Colors.red,
      duration:        const Duration(seconds: 3),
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
            child: Column(
              children: [
                const SizedBox(height: 20),
                SizedBox(
                  height: 80, width: 80,
                  child: Image.asset('images/Red Simple Medical Health Logo.png'),
                ),
                const SizedBox(height: 15),
                Text('إنشاء حساب ممرضة/ممرض',
                    style: GoogleFonts.cairo(
                        fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 25),

                // ── صورة شخصية ──────────────────────────────────
                GestureDetector(
                  onTap: () => _pickImage('profile'),
                  child: Container(
                    width: 120, height: 120,
                    decoration: BoxDecoration(
                      shape:  BoxShape.circle,
                      color:  Colors.grey.shade200,
                      border: Border.all(color: _primary, width: 2),
                    ),
                    child: _profileImage != null
                        ? ClipOval(
                            child: Image.file(_profileImage!, fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.camera_alt,
                                  size: 40, color: Colors.grey),
                              const SizedBox(height: 5),
                              Text('صورة شخصية',
                                  style: GoogleFonts.cairo(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 25),

                // ── الأسماء ──────────────────────────────────────
                _label('الاسم الأول', right: 270),
                const SizedBox(height: 10),
                _inputField(
                  controller: _fNameController,
                  hint: 'فاطمة',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'الاسم الأول مطلوب' : null,
                ),
                const SizedBox(height: 15),
                _label('الاسم الأوسط', right: 260),
                const SizedBox(height: 10),
                _inputField(
                  controller: _mNameController,
                  hint: 'محمد',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'الاسم الأوسط مطلوب' : null,
                ),
                const SizedBox(height: 15),
                _label('الاسم الأخير', right: 270),
                const SizedBox(height: 10),
                _inputField(
                  controller: _lNameController,
                  hint: 'علي',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'الاسم الأخير مطلوب' : null,
                ),
                const SizedBox(height: 15),
                _label('اسم المستخدم', right: 250),
                const SizedBox(height: 10),
                _inputField(
                  controller: _userNameController,
                  hint: 'nurse_fatma',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'اسم المستخدم مطلوب' : null,
                ),
                const SizedBox(height: 15),
                _label('الرقم القومي (14 رقم)', right: 220),
                const SizedBox(height: 10),
                _inputField(
                  controller: _ssnController,
                  hint:     '12345678901234',
                  keyboard: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'الرقم القومي مطلوب';
                    if (v.length != 14) return 'يجب أن يكون 14 رقم';
                    if (!RegExp(r'^\d+$').hasMatch(v)) return 'أرقام فقط';
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                _label('البريد الإلكتروني', right: 250),
                const SizedBox(height: 10),
                _inputField(
                  controller: _emailController,
                  hint:     'nurse@example.com',
                  keyboard: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                      return 'البريد الإلكتروني غير صحيح';
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                _label('الجنس', right: 310),
                const SizedBox(height: 10),
                _dropdownField(
                  value:    _selectedGender,
                  hint:     'اختر الجنس',
                  items:    const ['ذكر', 'أنثى'],
                  onChanged: (v) => setState(() => _selectedGender = v),
                ),
                const SizedBox(height: 15),
                _label('تاريخ الميلاد', right: 260),
                const SizedBox(height: 10),
                _dateField(
                  value: _selectedBirthDate,
                  hint:  'اختر تاريخ الميلاد',
                  onTap: _selectBirthDate,
                ),
                const SizedBox(height: 15),

                // ── المحافظة ──────────────────────────────────────
                _label('المحافظة', right: 280),
                const SizedBox(height: 10),
                _dropdownField(
                  value: _selectedGovernorate,
                  hint:  'اختر المحافظة',
                  items: _governorateCities.keys.toList(),
                  onChanged: (v) => setState(() {
                    _selectedGovernorate = v;
                    _selectedCity        = null;
                    _availableCities     = _governorateCities[v] ?? [];
                  }),
                ),
                const SizedBox(height: 15),

                // ── المدينة (تتغير حسب المحافظة) ──────────────────
                _label('المدينة', right: 300),
                const SizedBox(height: 10),
                _dropdownField(
                  value:    _selectedCity,
                  hint:     _selectedGovernorate == null
                      ? 'اختر المحافظة أولاً'
                      : 'اختر المدينة',
                  items:    _availableCities,
                  onChanged: _selectedGovernorate == null
                      ? null
                      : (v) => setState(() => _selectedCity = v),
                  disabled: _selectedGovernorate == null,
                ),
                const SizedBox(height: 15),

                // ── العنوان ──────────────────────────────────────
                _label('العنوان بالتفصيل', right: 240),
                const SizedBox(height: 10),
                _inputField(
                  controller: _addressController,
                  hint:       'شارع - رقم المبنى - الدور',
                  maxLines:   2,
                  validator:  (v) =>
                      v == null || v.isEmpty ? 'العنوان مطلوب' : null,
                ),
                const SizedBox(height: 15),
                _label('رقم الهاتف', right: 280),
                const SizedBox(height: 10),
                _inputField(
                  controller: _phoneController,
                  hint:     '01000000000',
                  keyboard: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'رقم الهاتف مطلوب';
                    if (v.length != 11) return 'يجب أن يكون 11 رقم';
                    if (!RegExp(r'^01[0-2,5]{1}[0-9]{8}$').hasMatch(v))
                      return 'رقم الهاتف غير صحيح';
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                _label('سنوات الخبرة', right: 260),
                const SizedBox(height: 10),
                _inputField(
                  controller: _experienceController,
                  hint:      '5 سنوات',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'سنوات الخبرة مطلوبة' : null,
                ),
                const SizedBox(height: 15),
                _label('الدرجة العلمية / المؤهل', right: 200),
                const SizedBox(height: 10),
                _inputField(
                  controller: _degreeController,
                  hint:      'بكالوريوس تمريض',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'الدرجة العلمية مطلوبة' : null,
                ),
                const SizedBox(height: 15),
                _label('مكان العمل (اختياري)', right: 230),
                const SizedBox(height: 10),
                _inputField(
                  controller: _workAtController,
                  hint: 'مستشفى النور',
                ),
                const SizedBox(height: 15),
                _label('التخصص', right: 290),
                const SizedBox(height: 10),
                _dropdownField(
                  value: _selectedSpecialty,
                  hint:  'اختر التخصص',
                  items: const [
                    'General', 'Emergency', 'ICU', 'CCU', 'NICU', 'PICU',
                    'OperatingRoom', 'RecoveryRoom', 'Surgical', 'Medical',
                    'Pediatric', 'Neonatal', 'Obstetric', 'Gynecology',
                    'Oncology', 'Cardiology', 'Neurology', 'Orthopedic',
                    'Dialysis', 'Psychiatric', 'BurnUnit', 'Trauma',
                    'HomeHealthcare', 'CommunityHealth', 'InfectionControl',
                    'Endoscopy', 'Anesthesia', 'PainManagement', 'HospiceCare',
                    'Rehabilitation', 'WoundCare', 'BloodBank', 'Vaccination',
                  ],
                  onChanged: (v) => setState(() => _selectedSpecialty = v),
                ),
                const SizedBox(height: 15),
                _label('السعر للساعة الواحدة (جنيه)', right: 190),
                const SizedBox(height: 10),
                _inputField(
                  controller: _pricePerDayController,
                  hint:     '500',
                  keyboard: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'السعر مطلوب';
                    if (double.tryParse(v) == null) return 'يرجى إدخال رقم صحيح';
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                _label('صورة الشهادة', right: 260),
                const SizedBox(height: 10),
                _imagePickerField(
                  image: _certificationImage,
                  hint:  'اختر صورة الشهادة',
                  onTap: () => _pickImage('certification'),
                ),
                const SizedBox(height: 15),
                _label('صورة الترخيص/بطاقة العمل', right: 180),
                const SizedBox(height: 10),
                _imagePickerField(
                  image: _credentialsImage,
                  hint:  'اختر صورة الترخيص',
                  onTap: () => _pickImage('credentials'),
                ),
                const SizedBox(height: 15),
                _label('كلمة السر', right: 280),
                const SizedBox(height: 10),
                _inputField(
                  controller: _passwordController,
                  hint:    '•••••••••',
                  obscure: !_isPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () =>
                        setState(() => _isPasswordVisible = !_isPasswordVisible),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                    if (v.length < 6) return 'يجب أن تكون 6 أحرف على الأقل';
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                _label('تأكيد كلمة السر', right: 240),
                const SizedBox(height: 10),
                _inputField(
                  controller: _confirmPasswordController,
                  hint:    '•••••••••',
                  obscure: !_isConfirmPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isConfirmPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () => setState(() =>
                        _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'تأكيد كلمة السر مطلوب';
                    if (v != _passwordController.text) return 'كلمة السر غير متطابقة';
                    return null;
                  },
                ),
                const SizedBox(height: 30),

                // ── زر التسجيل ───────────────────────────────────
                Center(
                  child: SizedBox(
                    height: 60, width: 380,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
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
                          : Text('إنشاء الحساب',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                  fontSize:   21,
                                  fontWeight: FontWeight.bold,
                                  color:      Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ─────────────────────────────────────────────────────────

  Widget _label(String text, {required double right}) {
    return Container(
      padding: EdgeInsets.only(right: right),
      child: Text(text,
          style: GoogleFonts.cairo(
              fontSize: 15, fontWeight: FontWeight.bold)),
    );
  }

  Widget _inputField({
    required TextEditingController  controller,
    required String                 hint,
    bool                            obscure   = false,
    TextInputType                   keyboard  = TextInputType.text,
    String? Function(String?)?      validator,
    Widget?                         suffixIcon,
    int                             maxLines  = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextFormField(
        controller:   controller,
        obscureText:  obscure,
        keyboardType: keyboard,
        maxLines:     maxLines,
        validator:    validator,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:         true,
          fillColor:      Colors.grey.shade100,
          suffixIcon:     suffixIcon,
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

  Widget _dropdownField({
    required String?                  value,
    required String                   hint,
    required List<String>             items,
    required void Function(String?)? onChanged,
    bool                              disabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: DropdownButtonFormField<String>(
        value:      value,
        onChanged:  onChanged,
        isExpanded: true,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:         true,
          fillColor:      disabled ? Colors.grey.shade200 : Colors.grey.shade100,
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
            .map((item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: GoogleFonts.cairo(fontSize: 16)),
                ))
            .toList(),
      ),
    );
  }

  Widget _dateField({
    required DateTime?    value,
    required String       hint,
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
                    ? '${value.day}/${value.month}/${value.year}'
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

  Widget _imagePickerField({
    required File?        image,
    required String       hint,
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
          child: Row(children: [
            if (image != null) ...[
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(
                      image: FileImage(image), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text('تم اختيار الصورة',
                    style: GoogleFonts.cairo(
                        fontSize: 16, color: Colors.green)),
              ),
            ] else ...[
              const Icon(Icons.image, color: _primary),
              const SizedBox(width: 15),
              Expanded(
                child: Text(hint,
                    style: GoogleFonts.cairo(
                        fontSize: 16, color: Colors.grey)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}