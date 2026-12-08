// lib/features/doctor/doctor_register_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/doctor/doctor_api_service.dart';
import 'package:graduation_project/features/doctor/email_verification_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart'; // ✅ أضف geolocator في pubspec.yaml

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
  final _priceController           = TextEditingController();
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

  // ✅ الموقع الجغرافي
  double? _latitude;
  double? _longitude;
  bool    _isLoadingLocation = false;
  String  _locationStatus    = 'لم يتم تحديد الموقع بعد';

  List<SpecializationModel> _specializations = [];

  final ImagePicker _picker = ImagePicker();

  static final _arabicOnly =
      FilteringTextInputFormatter.allow(RegExp(r'[\u0600-\u06FF\s]'));

  @override
  void initState() {
    super.initState();
    _loadSpecializations();
    _getCurrentLocation(); // ✅ جلب الموقع تلقائياً عند فتح الصفحة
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
    _priceController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ✅ دالة تحديد الموقع الجغرافي
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationStatus    = 'جاري تحديد الموقع...';
    });

    try {
      // تحقق من تفعيل خدمة الموقع
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationStatus    = 'خدمة الموقع غير مفعلة. يرجى تفعيلها.';
          _isLoadingLocation = false;
        });
        return;
      }

      // تحقق من الصلاحيات
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationStatus    = 'تم رفض صلاحية الموقع';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationStatus    = 'صلاحية الموقع محظورة نهائياً. يرجى التفعيل من الإعدادات.';
          _isLoadingLocation = false;
        });
        return;
      }

      // جلب الموقع
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (mounted) {
        setState(() {
          _latitude          = position.latitude;
          _longitude         = position.longitude;
          _locationStatus    = '✅ تم تحديد الموقع بنجاح';
          _isLoadingLocation = false;
        });
        print('📍 Location: $_latitude, $_longitude');
      }
    } catch (e) {
      print('❌ Location error: $e');
      if (mounted) {
        setState(() {
          _locationStatus    = 'فشل تحديد الموقع. تأكد من تفعيل GPS.';
          _isLoadingLocation = false;
        });
      }
    }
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

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGender == null)           { _showError('يرجى اختيار الجنس');         return; }
    if (_selectedGovernorate == null)      { _showError('يرجى اختيار المحافظة');       return; }
    if (_selectedCity == null)             { _showError('يرجى اختيار المدينة');        return; }
    if (_selectedBirthDate == null)        { _showError('يرجى اختيار تاريخ الميلاد'); return; }
    if (_selectedSpecializationId == null) { _showError('يرجى اختيار التخصص');        return; }

    // ✅ تحذير بدون إيقاف التسجيل لو الموقع مش متاح
    if (_latitude == null || _longitude == null) {
      final proceed = await _showLocationWarningDialog();
      if (!proceed) return;
    }

    final govNumStr = GovernorateCities.getNumericKey(_selectedGovernorate!);
    final govInt    = int.tryParse(govNumStr) ?? 0;
    if (govInt == 0) { _showError('المحافظة المختارة غير صحيحة'); return; }

    final price = double.tryParse(_priceController.text.trim());
    if (price == null) { _showError('سعر الكشف غير صحيح'); return; }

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
      print('  price: $price');
      print('  latitude: $_latitude  longitude: $_longitude');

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
        price:              price,
        password:           _passwordController.text,
        confirmPassword:    _confirmPasswordController.text,
        latitude:           _latitude,   // ✅
        longitude:          _longitude,  // ✅
      );

      print('📥 Register result: $result');

      if (!mounted) return;

      if (result['success'] == true) {
        final responseData = result['data'];
        String? userId;

        if (responseData is Map) {
          userId = responseData['userId']?.toString()
              ?? responseData['UserId']?.toString()
              ?? responseData['id']?.toString()
              ?? responseData['Id']?.toString()
              ?? responseData['obj']?.toString()
              ?? responseData['data']?.toString();
        } else if (responseData is String && responseData.isNotEmpty) {
          // ✅ الـ API يرجع userId مباشرة كـ String في حقل data
          userId = responseData;
        }

        print('✅ Registration success! userId: $userId');

        if (userId == null || userId.isEmpty) {
          _showSuccess('تم إنشاء الحساب بنجاح! تحقق من بريدك الإلكتروني لتفعيل الحساب.');
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) Navigator.pop(context);
          return;
        }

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

  // ✅ Dialog تحذير لو الموقع مش متاح
  Future<bool> _showLocationWarningDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تحذير: الموقع غير محدد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          'لم يتم تحديد موقعك الجغرافي. بدون الموقع لن يظهر عيادتك في نتائج البحث القريبة للمرضى.\n\nهل تريد المتابعة بدون موقع؟',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('لا، حدد الموقع', style: GoogleFonts.cairo(color: _primary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: Text('متابعة بدون موقع', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
    return result ?? false;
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

              // ✅ قسم تحديد الموقع
              _label('الموقع الجغرافي للعيادة'),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _latitude != null
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _latitude != null
                          ? Colors.green.shade300
                          : Colors.orange.shade300,
                    ),
                  ),
                  child: Row(children: [
                    Icon(
                      _latitude != null ? Icons.location_on : Icons.location_off,
                      color: _latitude != null ? Colors.green : Colors.orange,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _locationStatus,
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _latitude != null
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                            ),
                          ),
                          if (_latitude != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'خط العرض: ${_latitude!.toStringAsFixed(6)}\nخط الطول: ${_longitude!.toStringAsFixed(6)}',
                              style: GoogleFonts.cairo(
                                  fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _isLoadingLocation
                        ? const SizedBox(
                            width: 24, height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : TextButton.icon(
                            onPressed: _getCurrentLocation,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: Text(
                              _latitude != null ? 'تحديث' : 'تحديد',
                              style: GoogleFonts.cairo(fontSize: 13),
                            ),
                            style: TextButton.styleFrom(foregroundColor: _primary),
                          ),
                  ]),
                ),
              ),
              const SizedBox(height: 15),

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
              _label('سعر الكشف (بالجنيه)'),
              const SizedBox(height: 10),
              _inputField(
                controller: _priceController, hint: '300',
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'سعر الكشف مطلوب';
                  final parsed = double.tryParse(v.trim());
                  if (parsed == null) return 'يرجى إدخال رقم صحيح';
                  if (parsed <= 0)    return 'يجب أن يكون السعر أكبر من صفر';
                  return null;
                },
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