// lib/features/nurse/NurseAuthentication/nurse_register_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_email_verification.dart';
import 'package:image_picker/image_picker.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_api_service.dart';

class NurseRegisterPage extends StatefulWidget {
  const NurseRegisterPage({super.key});

  @override
  State<NurseRegisterPage> createState() => _NurseRegisterPageState();
}

class _NurseRegisterPageState extends State<NurseRegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _fNameController           = TextEditingController();
  final TextEditingController _mNameController           = TextEditingController();
  final TextEditingController _lNameController           = TextEditingController();
  final TextEditingController _ssnController             = TextEditingController();
  final TextEditingController _userNameController        = TextEditingController();
  final TextEditingController _emailController           = TextEditingController();
  final TextEditingController _cityController            = TextEditingController();
  final TextEditingController _addressController         = TextEditingController();
  final TextEditingController _phoneController           = TextEditingController();
  final TextEditingController _experienceController      = TextEditingController();
  final TextEditingController _degreeController          = TextEditingController();
  final TextEditingController _pricePerDayController     = TextEditingController();
  final TextEditingController _passwordController        = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String?   _selectedGender;
  String?   _selectedGovernorate;
  DateTime? _selectedBirthDate;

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
    _cityController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    _degreeController.dispose();
    _pricePerDayController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(String imageType) async {
    try {
      final XFile? image = await _picker.pickImage(
        source:       ImageSource.gallery,
        imageQuality: 80,
      );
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
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF0165FB)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedBirthDate = picked);
  }

  // ✅ دالة التسجيل مع التوجيه لصفحة التحقق
  Future<void> _register() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedGender == null) {
        _showError('يرجى اختيار الجنس');
        return;
      }
      if (_selectedGovernorate == null) {
        _showError('يرجى اختيار المحافظة');
        return;
      }
      if (_selectedBirthDate == null) {
        _showError('يرجى اختيار تاريخ الميلاد');
        return;
      }

      setState(() => _isLoading = true);

      try {
        final birthDateFormatted =
            '${_selectedBirthDate!.year}-'
            '${_selectedBirthDate!.month.toString().padLeft(2, '0')}-'
            '${_selectedBirthDate!.day.toString().padLeft(2, '0')}';

        final result = await NurseApiService.registerNurse(
          fName:            _fNameController.text.trim(),
          mName:            _mNameController.text.trim(),
          lName:            _lNameController.text.trim(),
          ssn:              _ssnController.text.trim(),
          userName:         _userNameController.text.trim(),
          email:            _emailController.text.trim(),
          gender:           _selectedGender == 'ذكر' ? 0 : 1,
          profileImage:     _profileImage,
          birthDate:        birthDateFormatted,
          governorate:      _getGovernorateValue(_selectedGovernorate!),
          city:             _cityController.text.trim(),
          addressInDetails: _addressController.text.trim(),
          phone:            _phoneController.text.trim(),
          experence:        _experienceController.text.trim(),
          degree:           _degreeController.text.trim(),
          certificationImage: _certificationImage,
          credentialsImage: _credentialsImage,
          pricePerDay:      double.parse(_pricePerDayController.text.trim()),
          password:         _passwordController.text,
          confirmPassword:  _confirmPasswordController.text,
        );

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

          print('✅ Nurse Registration success! userId: $userId');

          if (userId == null || userId.isEmpty) {
            // لو الـ API مش بيرجع userId
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                'تم إنشاء الحساب بنجاح! تحقق من بريدك الإلكتروني لتفعيل الحساب.',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.green,
            ));
            await Future.delayed(const Duration(seconds: 2));
            if (mounted) Navigator.pop(context);
            return;
          }

          // ✅ لو رجع userId — انتقل لصفحة التحقق
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
              'تم إنشاء الحساب! يرجى تأكيد بريدك الإلكتروني',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.green,
          ));
          await Future.delayed(const Duration(milliseconds: 700));

          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => NurseEmailVerificationPage(
                  userId: userId!,
                  email:  _emailController.text.trim(),
                ),
              ),
            );
          }
        } else {
          _showError(result['message'] ?? 'حدث خطأ في التسجيل');
        }
      } catch (e) {
        print('❌ Register Error: $e');
        if (mounted) _showError('حدث خطأ غير متوقع');
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // Helper للحصول على قيمة المحافظة
  int _getGovernorateValue(String governorate) {
    final Map<String, int> governorateMap = {
      'القاهرة':      0,
      'الإسكندرية':   1,
      'الجيزة':       2,
      'الإسماعيلية':  3,
      'بورسعيد':      4,
      'السويس':       5,
      'الدقهلية':     6,
      'الشرقية':      7,
      'القليوبية':    8,
      'كفر الشيخ':    9,
      'الغربية':      10,
      'المنوفية':     11,
      'البحيرة':      12,
      'دمياط':        13,
      'الفيوم':       14,
      'بني سويف':     15,
      'المنيا':       16,
      'أسيوط':        17,
      'سوهاج':        18,
      'قنا':          19,
      'الأقصر':       20,
      'أسوان':        21,
      'البحر الأحمر': 22,
      'الوادي الجديد':23,
      'مطروح':        24,
      'شمال سيناء':   25,
      'جنوب سيناء':   26,
    };
    return governorateMap[governorate] ?? 0;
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

                Text(
                  'إنشاء حساب ممرضة/ممرض',
                  style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w700),
                ),

                const SizedBox(height: 25),

                // ── صورة شخصية ─────────────────────────
                GestureDetector(
                  onTap: () => _pickImage('profile'),
                  child: Container(
                    width: 120, height: 120,
                    decoration: BoxDecoration(
                      shape:  BoxShape.circle,
                      color:  Colors.grey.shade200,
                      border: Border.all(color: const Color(0xFF0165FB), width: 2),
                    ),
                    child: _profileImage != null
                        ? ClipOval(
                            child: Image.file(_profileImage!, fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                              const SizedBox(height: 5),
                              Text('صورة شخصية',
                                  style: GoogleFonts.cairo(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 25),

                // ── الاسم الأول ─────────────────────────
                _label('الاسم الأول', right: 270),
                const SizedBox(height: 10),
                _inputField(
                  controller: _fNameController, hint: 'فاطمة',
                  validator:  (v) => v == null || v.isEmpty ? 'الاسم الأول مطلوب' : null,
                ),

                const SizedBox(height: 15),
                _label('الاسم الأوسط', right: 260),
                const SizedBox(height: 10),
                _inputField(
                  controller: _mNameController, hint: 'محمد',
                  validator:  (v) => v == null || v.isEmpty ? 'الاسم الأوسط مطلوب' : null,
                ),

                const SizedBox(height: 15),
                _label('الاسم الأخير', right: 270),
                const SizedBox(height: 10),
                _inputField(
                  controller: _lNameController, hint: 'علي',
                  validator:  (v) => v == null || v.isEmpty ? 'الاسم الأخير مطلوب' : null,
                ),

                const SizedBox(height: 15),
                _label('اسم المستخدم', right: 250),
                const SizedBox(height: 10),
                _inputField(
                  controller: _userNameController, hint: 'nurse_fatma',
                  validator:  (v) => v == null || v.isEmpty ? 'اسم المستخدم مطلوب' : null,
                ),

                const SizedBox(height: 15),
                _label('الرقم القومي (14 رقم)', right: 220),
                const SizedBox(height: 10),
                _inputField(
                  controller: _ssnController, hint: '12345678901234',
                  keyboard:   TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'الرقم القومي مطلوب';
                    if (v.length != 14)         return 'يجب أن يكون 14 رقم';
                    if (!RegExp(r'^\d+$').hasMatch(v)) return 'أرقام فقط';
                    return null;
                  },
                ),

                const SizedBox(height: 15),
                _label('البريد الإلكتروني', right: 250),
                const SizedBox(height: 10),
                _inputField(
                  controller: _emailController, hint: 'nurse@example.com',
                  keyboard:   TextInputType.emailAddress,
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
                  value:     _selectedGender,
                  hint:      'اختر الجنس',
                  items:     ['ذكر', 'أنثى'],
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
                _label('المحافظة', right: 280),
                const SizedBox(height: 10),
                _dropdownField(
                  value: _selectedGovernorate,
                  hint:  'اختر المحافظة',
                  items: [
                    'القاهرة', 'الإسكندرية', 'الجيزة', 'الإسماعيلية',
                    'بورسعيد', 'السويس', 'الدقهلية', 'الشرقية',
                    'القليوبية', 'كفر الشيخ', 'الغربية', 'المنوفية',
                    'البحيرة', 'دمياط', 'الفيوم', 'بني سويف',
                    'المنيا', 'أسيوط', 'سوهاج', 'قنا',
                    'الأقصر', 'أسوان', 'البحر الأحمر', 'الوادي الجديد',
                    'مطروح', 'شمال سيناء', 'جنوب سيناء',
                  ],
                  onChanged: (v) => setState(() => _selectedGovernorate = v),
                ),

                const SizedBox(height: 15),
                _label('المدينة', right: 300),
                const SizedBox(height: 10),
                _inputField(
                  controller: _cityController, hint: 'مدينة نصر',
                  validator:  (v) => v == null || v.isEmpty ? 'المدينة مطلوبة' : null,
                ),

                const SizedBox(height: 15),
                _label('العنوان بالتفصيل', right: 240),
                const SizedBox(height: 10),
                _inputField(
                  controller: _addressController,
                  hint:       'شارع - رقم المبنى - الدور',
                  maxLines:   2,
                  validator:  (v) => v == null || v.isEmpty ? 'العنوان مطلوب' : null,
                ),

                const SizedBox(height: 15),
                _label('رقم الهاتف', right: 280),
                const SizedBox(height: 10),
                _inputField(
                  controller: _phoneController, hint: '01000000000',
                  keyboard:   TextInputType.phone,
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
                  controller: _experienceController, hint: '5 سنوات',
                  validator:  (v) => v == null || v.isEmpty ? 'سنوات الخبرة مطلوبة' : null,
                ),

                const SizedBox(height: 15),
                _label('الدرجة العلمية / المؤهل', right: 200),
                const SizedBox(height: 10),
                _inputField(
                  controller: _degreeController, hint: 'بكالوريوس تمريض',
                  validator:  (v) => v == null || v.isEmpty ? 'الدرجة العلمية مطلوبة' : null,
                ),

                const SizedBox(height: 15),
                _label('السعر لليوم الواحد (جنيه)', right: 190),
                const SizedBox(height: 10),
                _inputField(
                  controller: _pricePerDayController, hint: '500',
                  keyboard:   TextInputType.number,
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
                  controller: _passwordController, hint: '•••••••••',
                  obscure:    !_isPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                        _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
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
                _label('تأكيد كلمة السر', right: 240),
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
                    onPressed: () => setState(
                        () => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'تأكيد كلمة السر مطلوب';
                    if (v != _passwordController.text) return 'كلمة السر غير متطابقة';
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
                        backgroundColor: const Color(0xFF0165FB),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 25, width: 25,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 3))
                          : Text(
                              'إنشاء الحساب',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                  fontSize:   21,
                                  fontWeight: FontWeight.bold,
                                  color:      Colors.white),
                            ),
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

  // ── Helper Widgets ──────────────────────────────────────────
  Widget _label(String text, {required double right}) {
    return Container(
      padding: EdgeInsets.only(right: right),
      child: Text(text,
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    bool obscure                    = false,
    TextInputType keyboard          = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    int maxLines                    = 1,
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
              borderSide:   BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: Color(0xFF0165FB), width: 1.4)),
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
    required String?          value,
    required String           hint,
    required List<String>     items,
    required void Function(String?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: DropdownButtonFormField<String>(
        value: value,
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
              borderSide:   const BorderSide(color: Color(0xFF0165FB), width: 1.4)),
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
                    color:    value != null ? Colors.black : Colors.grey),
              ),
              const Icon(Icons.calendar_today, color: Color(0xFF0165FB)),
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
                    style: GoogleFonts.cairo(fontSize: 16, color: Colors.green)),
              ),
            ] else ...[
              const Icon(Icons.image, color: Color(0xFF0165FB)),
              const SizedBox(width: 15),
              Expanded(
                child: Text(hint,
                    style: GoogleFonts.cairo(fontSize: 16, color: Colors.grey)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}