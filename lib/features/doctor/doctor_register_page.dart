// lib/features/doctor/doctor_register_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/doctor_api_service.dart';
import 'package:graduation_project/features/doctor/email_verification_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

class DoctorRegisterPage extends StatefulWidget {
  const DoctorRegisterPage({super.key});

  @override
  State<DoctorRegisterPage> createState() => _DoctorRegisterPageState();
}

class _DoctorRegisterPageState extends State<DoctorRegisterPage> {
  static const Color _primary = Color(0xFF0165FB);
  final _formKey = GlobalKey<FormState>();

  // ── Controllers ────────────────────────────────────────────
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
  final _passwordController        = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // ── State ──────────────────────────────────────────────────
  String?   _selectedGender;
  String?   _selectedGovernorate;
  String?   _selectedCity;
  String?   _selectedSpecializationId;
  String?   _selectedSpecializationName;
  DateTime? _selectedBirthDate;

  File? _profileImage;
  File? _certificationImage;
  File? _credentialsImage;

  bool _isPasswordVisible        = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading                = false;
  bool _isLoadingSpecializations = false;

  List<SpecializationModel> _specializations = [];

  final ImagePicker _picker = ImagePicker();

  static final _arabicOnly =
      FilteringTextInputFormatter.allow(RegExp(r'[\u0600-\u06FF\s]'));

  @override
  void initState() {
    super.initState();
    _loadSpecializations();
  }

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
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadSpecializations() async {
    setState(() => _isLoadingSpecializations = true);
    try {
      final specs = await MedixApiService.getSpecializations();
      if (mounted) setState(() => _specializations = specs);
    } catch (e) {
      _showError('حدث خطأ في تحميل التخصصات');
    } finally {
      if (mounted) setState(() => _isLoadingSpecializations = false);
    }
  }

  Future<void> _pickImage(String imageType) async {
    try {
      final XFile? image =
          await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (image != null) {
        final file = File(image.path);
        if (!await file.exists()) { _showError('الصورة غير موجودة'); return; }
        setState(() {
          if (imageType == 'profile')       _profileImage       = file;
          if (imageType == 'certification') _certificationImage = file;
          if (imageType == 'credentials')   _credentialsImage   = file;
        });
      }
    } catch (e) {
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

  // ══════════════════════════════════════════════════════════
  // ✅ FIXED REGISTER
  // ══════════════════════════════════════════════════════════
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGender == null)           { _showError('يرجى اختيار الجنس');         return; }
    if (_selectedGovernorate == null)      { _showError('يرجى اختيار المحافظة');       return; }
    if (_selectedCity == null)             { _showError('يرجى اختيار المدينة');        return; }
    if (_selectedBirthDate == null)        { _showError('يرجى اختيار تاريخ الميلاد'); return; }
    if (_selectedSpecializationId == null) { _showError('يرجى اختيار التخصص');        return; }

    final govNumStr = GovernorateCities.getNumericKey(_selectedGovernorate!);
    final govInt    = int.tryParse(govNumStr) ?? 0;
    if (govInt == 0) { _showError('المحافظة المختارة غير صحيحة'); return; }

    setState(() => _isLoading = true);

    try {
      final birthDate =
          '${_selectedBirthDate!.year}-'
          '${_selectedBirthDate!.month.toString().padLeft(2, '0')}-'
          '${_selectedBirthDate!.day.toString().padLeft(2, '0')}';

      print('📤 Calling registerDoctor...');
      print('  birthDate: $birthDate');
      print('  governorate: $govInt');
      print('  specializationId: $_selectedSpecializationId');

      final result = await DoctorApiService.registerDoctor(
        fName:              _fNameController.text.trim(),
        mName:              _mNameController.text.trim(),
        lName:              _lNameController.text.trim(),
        ssn:                _ssnController.text.trim(),
        userName:           _userNameController.text.trim(),
        email:              _emailController.text.trim(),
        gender:             _selectedGender == 'ذكر' ? 0 : 1,
        profileImage:       _profileImage,
        birthDate:          birthDate,
        governorate:        govInt,
        city:               _selectedCity!,
        addressInDetails:   _addressController.text.trim(),
        phone:              _phoneController.text.trim(),
        experence:          _experienceController.text.trim(),
        degree:             _degreeController.text.trim(),
        certificationImage: _certificationImage,
        credentialsImage:   _credentialsImage,
        specializationId:   _selectedSpecializationId!,
        password:           _passwordController.text,
        confirmPassword:    _confirmPasswordController.text,
      );

      print('📥 Register result: $result');

      if (!mounted) return;

      if (result['success'] == true) {
        // ✅ استخراج userId من الـ response
        final responseData = result['data'];
        String? userId;

        if (responseData is Map) {
          userId = responseData['userId']?.toString()
              ?? responseData['UserId']?.toString()
              ?? responseData['id']?.toString()
              ?? responseData['Id']?.toString()
              ?? responseData['obj']?.toString()
              ?? responseData['data']?.toString();
        }

        print('✅ Registration success! userId: $userId');

        if (userId == null || userId.isEmpty) {
          // لو الـ API مش بيرجع userId
          _showSuccess('تم إنشاء الحساب بنجاح! تحقق من بريدك الإلكتروني لتفعيل الحساب.');
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) Navigator.pop(context);
          return;
        }

        // ✅ لو رجع userId — انتقل لصفحة التحقق
        _showSuccess('تم إنشاء الحساب! يرجى تأكيد بريدك الإلكتروني');
        await Future.delayed(const Duration(milliseconds: 700));

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => EmailVerificationPage(
                userId: userId!,
                email:  _emailController.text.trim(),
              ),
            ),
          );
        }
      } else {
        // ✅ عرض الرسالة الحقيقية من الـ API
        final errorMsg = result['message'] ?? 'حدث خطأ في التسجيل';
        print('❌ Registration failed: $errorMsg');
        _showError(errorMsg);
      }
    } catch (e) {
      print('❌ Exception in _register: $e');
      if (mounted) _showError('خطأ غير متوقع: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: Colors.red,
      duration:        const Duration(seconds: 5),
    ));
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: Colors.green,
      duration:        const Duration(seconds: 3),
    ));
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon:      const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(children: [
              const SizedBox(height: 20),
              SizedBox(
                height: 80, width: 80,
                child: Image.asset('images/Red Simple Medical Health Logo.png'),
              ),
              const SizedBox(height: 15),
              Text('إنشاء حساب دكتور',
                  style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 25),

              // صورة شخصية
              GestureDetector(
                onTap: () => _pickImage('profile'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  child: Container(
                    width: double.infinity, height: 80,
                    decoration: BoxDecoration(
                      color:        Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(5),
                      border:       Border.all(color: _primary),
                    ),
                    child: _profileImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Image.file(_profileImage!,
                                fit: BoxFit.cover, width: double.infinity))
                        : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.camera_alt_outlined, size: 35, color: _primary),
                            const SizedBox(height: 8),
                            Text('إضافة صورة شخصية (اختياري)',
                                style: GoogleFonts.cairo(fontSize: 14, color: _primary)),
                          ]),
                  ),
                ),
              ),
              const SizedBox(height: 25),

              // الاسم الأول
              _label('الاسم الأول  (بالعربية)'),
              const SizedBox(height: 10),
              _inputField(
                controller:      _fNameController,
                hint:            'أحمد',
                inputFormatters: [_arabicOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الاسم الأول مطلوب';
                  if (!RegExp(r'^[\u0600-\u06FF\s]+$').hasMatch(v.trim()))
                    return 'يرجى الكتابة بالعربية فقط';
                  return null;
                },
              ),

              // الاسم الأوسط
              const SizedBox(height: 15),
              _label('الاسم الأوسط  (بالعربية)'),
              const SizedBox(height: 10),
              _inputField(
                controller:      _mNameController,
                hint:            'محمد',
                inputFormatters: [_arabicOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الاسم الأوسط مطلوب';
                  if (!RegExp(r'^[\u0600-\u06FF\s]+$').hasMatch(v.trim()))
                    return 'يرجى الكتابة بالعربية فقط';
                  return null;
                },
              ),

              // الاسم الأخير
              const SizedBox(height: 15),
              _label('الاسم الأخير  (بالعربية)'),
              const SizedBox(height: 10),
              _inputField(
                controller:      _lNameController,
                hint:            'علي',
                inputFormatters: [_arabicOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الاسم الأخير مطلوب';
                  if (!RegExp(r'^[\u0600-\u06FF\s]+$').hasMatch(v.trim()))
                    return 'يرجى الكتابة بالعربية فقط';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('اسم المستخدم'),
              const SizedBox(height: 10),
              _inputField(
                controller: _userNameController, hint: 'dr_ahmed',
                validator: (v) {
                  if (v == null || v.isEmpty) return 'اسم المستخدم مطلوب';
                  if (v.contains(' '))        return 'بدون مسافات';
                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v))
                    return 'حروف إنجليزية وأرقام و _ فقط';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('الرقم القومي (14 رقم)'),
              const SizedBox(height: 10),
              _inputField(
                controller: _ssnController, hint: '12345678901234',
                keyboard: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.isEmpty) return 'الرقم القومي مطلوب';
                  if (v.length != 14)         return 'يجب أن يكون 14 رقم';
                  if (!RegExp(r'^\d+$').hasMatch(v)) return 'أرقام فقط';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('البريد الإلكتروني'),
              const SizedBox(height: 10),
              _inputField(
                controller: _emailController, hint: 'doctor@gmail.com',
                keyboard: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'البريد الإلكتروني مطلوب';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                    return 'البريد غير صحيح';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('الجنس'),
              const SizedBox(height: 10),
              _dropdownField(
                value: _selectedGender, hint: 'اختر الجنس', items: ['ذكر', 'أنثى'],
                onChanged: (v) => setState(() => _selectedGender = v),
              ),

              const SizedBox(height: 15),
              _label('تاريخ الميلاد'),
              const SizedBox(height: 10),
              _dateField(
                  value: _selectedBirthDate,
                  hint:  'اختر تاريخ الميلاد',
                  onTap: _selectBirthDate),

              const SizedBox(height: 15),
              _label('المحافظة'),
              const SizedBox(height: 10),
              _dropdownField(
                value: _selectedGovernorate,
                hint:  'اختر المحافظة',
                items: GovernorateCities.getAllGovernorates(),
                onChanged: (v) => setState(() {
                  _selectedGovernorate = v;
                  _selectedCity        = null;
                }),
              ),

              const SizedBox(height: 15),
              _label('المدينة'),
              const SizedBox(height: 10),
              _selectedGovernorate == null
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color:        Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border:       Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(children: [
                          Icon(Icons.location_city,
                              color: Colors.grey.shade400, size: 20),
                          const SizedBox(width: 10),
                          Text('اختر المحافظة أولاً',
                              style: GoogleFonts.cairo(
                                  color: Colors.grey.shade400, fontSize: 16)),
                        ]),
                      ),
                    )
                  : _dropdownField(
                      value: _selectedCity,
                      hint:  'اختر المدينة',
                      items: GovernorateCities.getCities(_selectedGovernorate!),
                      onChanged: (v) => setState(() => _selectedCity = v),
                    ),

              const SizedBox(height: 15),
              _label('العنوان بالتفصيل'),
              const SizedBox(height: 10),
              _inputField(
                controller: _addressController,
                hint:       'شارع - رقم المبنى - الدور',
                maxLines:   2,
                validator:  (v) => v!.isEmpty ? 'العنوان مطلوب' : null,
              ),

              const SizedBox(height: 15),
              _label('رقم الهاتف'),
              const SizedBox(height: 10),
              _inputField(
                controller: _phoneController, hint: '01012345678',
                keyboard: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.isEmpty) return 'رقم الهاتف مطلوب';
                  if (v.length != 11)         return 'يجب أن يكون 11 رقم';
                  if (!RegExp(r'^01[0-2,5]{1}[0-9]{8}$').hasMatch(v))
                    return 'رقم الهاتف غير صحيح';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('التخصص'),
              const SizedBox(height: 10),
              _isLoadingSpecializations
                  ? const Center(
                      child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator()))
                  : _specializations.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: InkWell(
                            onTap: _loadSpecializations,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 16),
                              decoration: BoxDecoration(
                                color:        Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(children: [
                                Icon(Icons.refresh,
                                    color: Colors.red.shade400, size: 20),
                                const SizedBox(width: 10),
                                Text('فشل تحميل التخصصات - اضغط للإعادة',
                                    style: GoogleFonts.cairo(
                                        color: Colors.red.shade400,
                                        fontSize: 14)),
                              ]),
                            ),
                          ),
                        )
                      : _dropdownField(
                          value: _selectedSpecializationName,
                          hint:  'اختر التخصص',
                          items: _specializations.map((s) => s.name).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            final found = _specializations
                                .where((s) => s.name == v)
                                .toList();
                            setState(() {
                              _selectedSpecializationName = v;
                              _selectedSpecializationId   =
                                  found.isNotEmpty ? found.first.id : null;
                            });
                          },
                        ),

              const SizedBox(height: 15),
              _label('سنوات الخبرة'),
              const SizedBox(height: 10),
              _inputField(
                controller: _experienceController, hint: '5',
                keyboard: TextInputType.text,
                validator:  (v) => v!.isEmpty ? 'سنوات الخبرة مطلوبة' : null,
              ),

              const SizedBox(height: 15),
              _label('الدرجة العلمية'),
              const SizedBox(height: 10),
              _inputField(
                controller: _degreeController, hint: 'بكالوريوس طب وجراحة',
                validator:  (v) => v!.isEmpty ? 'الدرجة العلمية مطلوبة' : null,
              ),

              const SizedBox(height: 15),
              _label('صورة الشهادة'),
              const SizedBox(height: 10),
              _imagePickerField(
                  image:  _certificationImage,
                  hint:   'اختر صورة الشهادة',
                  onTap:  () => _pickImage('certification')),

              const SizedBox(height: 15),
              _label('صورة الترخيص الطبي'),
              const SizedBox(height: 10),
              _imagePickerField(
                  image:  _credentialsImage,
                  hint:   'اختر صورة الترخيص',
                  onTap:  () => _pickImage('credentials')),

              const SizedBox(height: 15),
              _label('كلمة السر'),
              const SizedBox(height: 10),
              _inputField(
                controller: _passwordController, hint: '•••••••••',
                obscure:    !_isPasswordVisible,
                suffixIcon: IconButton(
                  icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.grey),
                  onPressed: () =>
                      setState(() => _isPasswordVisible = !_isPasswordVisible),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'كلمة السر مطلوبة';
                  if (v.length < 6)           return 'يجب أن تكون 6 أحرف على الأقل';
                  return null;
                },
              ),

              const SizedBox(height: 15),
              _label('تأكيد كلمة السر'),
              const SizedBox(height: 10),
              _inputField(
                controller: _confirmPasswordController, hint: '•••••••••',
                obscure:    !_isConfirmPasswordVisible,
                suffixIcon: IconButton(
                  icon: Icon(
                      _isConfirmPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.grey),
                  onPressed: () => setState(() =>
                      _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'تأكيد كلمة السر مطلوب';
                  if (v != _passwordController.text)
                    return 'كلمة السر غير متطابقة';
                  return null;
                },
              ),

              const SizedBox(height: 30),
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
                            style: GoogleFonts.cairo(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ]),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // HELPER WIDGETS
  // ══════════════════════════════════════════════════════════
  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(right: 15),
    child: Align(
        alignment: Alignment.centerRight,
        child: Text(text,
            style: GoogleFonts.cairo(
                fontSize: 15, fontWeight: FontWeight.bold))),
  );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final isArabic =
        inputFormatters?.any((f) => f == _arabicOnly) ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextFormField(
        controller:      controller,
        obscureText:     obscure,
        keyboardType:    keyboard,
        maxLines:        maxLines,
        validator:       validator,
        inputFormatters: inputFormatters,
        textDirection:   isArabic ? TextDirection.rtl : null,
        textAlign:       isArabic ? TextAlign.right : TextAlign.left,
        decoration: InputDecoration(
          hintText:          hint,
          hintTextDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          hintStyle:         GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding:    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:            true,
          fillColor:         Colors.grey.shade100,
          suffixIcon:        suffixIcon,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: _primary, width: 1.4)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Colors.red)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Colors.red, width: 1.4)),
        ),
      ),
    );
  }

  Widget _dropdownField({
    required String?   value,
    required String    hint,
    required List<String> items,
    required void Function(String?)? onChanged,
  }) {
    final validValue = items.contains(value) ? value : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: DropdownButtonFormField<String>(
        value: validValue, isExpanded: true,
        decoration: InputDecoration(
          hintText:       hint,
          hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 16),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          filled:         true,
          fillColor:      Colors.grey.shade100,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: _primary, width: 1.4)),
        ),
        items: items
            .map((item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: GoogleFonts.cairo(fontSize: 16)),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _dateField({
    required DateTime? value,
    required String    hint,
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
              ]),
        ),
      ),
    );
  }

  Widget _imagePickerField({
    required File? image,
    required String hint,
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
                          fontSize: 16, color: Colors.green))),
            ] else ...[
              const Icon(Icons.image, color: _primary),
              const SizedBox(width: 15),
              Expanded(
                  child: Text(hint,
                      style:
                          GoogleFonts.cairo(fontSize: 16, color: Colors.grey))),
            ],
          ]),
        ),
      ),
    );
  }
}