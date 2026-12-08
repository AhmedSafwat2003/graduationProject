import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/auth_api_service.dart';

/// صفحة تعديل الملف الشخصي للصيدلية
/// تستخدم: PUT /api/Authentication/UpdateProfile
class UpdateProfilePage extends StatefulWidget {
  /// يمكن تمرير القيم الحالية مسبقاً (اختياري)
  final String? initialUserName;
  final String? initialEmail;
  final String? initialGovernorate;
  final String? initialAddress;
  final String? initialCity;

  const UpdateProfilePage({
    Key? key,
    this.initialUserName,
    this.initialEmail,
    this.initialGovernorate,
    this.initialAddress,
    this.initialCity,
  }) : super(key: key);

  @override
  State<UpdateProfilePage> createState() => _UpdateProfilePageState();
}

class _UpdateProfilePageState extends State<UpdateProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _userNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _governorateCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;

  File? _pickedImage;
  bool  _isLoading = false;

  // قائمة المحافظات المصرية
  static const List<String> _governorates = [
    'Cairo', 'Alexandria', 'Giza', 'Qalyubia', 'Port Said',
    'Suez', 'Ismailia', 'Sharqia', 'Dakahlia', 'Beheira',
    'Kafr el-Sheikh', 'Gharbia', 'Monufia', 'Faiyum', 'Beni Suef',
    'Minya', 'Asyut', 'Sohag', 'Qena', 'Luxor', 'Aswan',
    'Red Sea', 'New Valley', 'Matrouh', 'North Sinai', 'South Sinai',
    'Damietta',
  ];

  String? _selectedGovernorate;

  @override
  void initState() {
    super.initState();
    _userNameCtrl   = TextEditingController(text: widget.initialUserName ?? '');
    _emailCtrl      = TextEditingController(text: widget.initialEmail ?? '');
    _governorateCtrl = TextEditingController(text: widget.initialGovernorate ?? '');
    _addressCtrl    = TextEditingController(text: widget.initialAddress ?? '');
    _cityCtrl       = TextEditingController(text: widget.initialCity ?? '');

    _selectedGovernorate = _governorates.contains(widget.initialGovernorate)
        ? widget.initialGovernorate
        : null;
  }

  @override
  void dispose() {
    _userNameCtrl.dispose();
    _emailCtrl.dispose();
    _governorateCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  // ── اختيار صورة ─────────────────────────────────────────────
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final source = await _showImageSourceDialog();
    if (source == null) return;

    final picked = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  Future<ImageSource?> _showImageSourceDialog() async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('اختر مصدر الصورة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: Color(0xFF1A73E8)),
                title: const Text('الكاميرا'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: Color(0xFF1A73E8)),
                title: const Text('معرض الصور'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── حفظ التعديلات ────────────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await AuthApiService.updateProfile(
        userName:    _userNameCtrl.text.trim(),
        email:       _emailCtrl.text.trim(),
        governorate: _selectedGovernorate ?? _governorateCtrl.text.trim(),
        address:     _addressCtrl.text.trim(),
        city:        _cityCtrl.text.trim(),
        image:       _pickedImage,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSnack('تم تحديث الملف الشخصي بنجاح ✅', Colors.green);
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) Navigator.pop(context, true); // true = تم التحديث
      } else {
        _showSnack(result['message'] ?? 'فشل التحديث', Colors.red);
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
        title: const Text('تعديل الملف الشخصي',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // ── صورة الملف الشخصي ──────────────────────────
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 55,
                      backgroundColor: const Color(0xFFE8F0FE),
                      backgroundImage: _pickedImage != null
                          ? FileImage(_pickedImage!) as ImageProvider
                          : null,
                      child: _pickedImage == null
                          ? const Icon(Icons.local_pharmacy,
                              color: Color(0xFF1A73E8), size: 48)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFF1A73E8),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),
              const Text('اضغط لتغيير الصورة',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 24),

              // ── الحقول ─────────────────────────────────────
              _buildField(
                controller: _userNameCtrl,
                label:      'اسم المستخدم',
                icon:       Icons.person_outline,
                hint:       'nurse_ahmed',
                validator:  (v) =>
                    (v == null || v.trim().isEmpty) ? 'اسم المستخدم مطلوب' : null,
              ),
              const SizedBox(height: 14),

              _buildField(
                controller:   _emailCtrl,
                label:        'البريد الإلكتروني',
                icon:         Icons.email_outlined,
                hint:         'example@mail.com',
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'البريد مطلوب';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                      .hasMatch(v.trim())) {
                    return 'صيغة البريد غير صحيحة';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── المحافظة (Dropdown) ──────────────────────
              _buildDropdown(),
              const SizedBox(height: 14),

              _buildField(
                controller: _cityCtrl,
                label:      'المدينة',
                icon:       Icons.location_city_outlined,
                hint:       'دمنهور',
                validator:  (v) =>
                    (v == null || v.trim().isEmpty) ? 'المدينة مطلوبة' : null,
              ),
              const SizedBox(height: 14),

              _buildField(
                controller: _addressCtrl,
                label:      'العنوان التفصيلي',
                icon:       Icons.map_outlined,
                hint:       'شارع 15، بجوار المستشفى',
                maxLines:   2,
                validator:  (v) =>
                    (v == null || v.trim().isEmpty) ? 'العنوان مطلوب' : null,
              ),
              const SizedBox(height: 30),

              // ── زر الحفظ ────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _save,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isLoading ? 'جاري الحفظ...' : 'حفظ التعديلات',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A73E8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── زر إلغاء ────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF1A73E8)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('إلغاء',
                      style: TextStyle(
                          color: Color(0xFF1A73E8),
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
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
          controller:   controller,
          keyboardType: keyboardType,
          maxLines:     maxLines,
          textAlign:    TextAlign.right,
          validator:    validator,
          decoration: InputDecoration(
            hintText:     hint,
            hintStyle:    const TextStyle(color: Colors.grey, fontSize: 13),
            prefixIcon:   Icon(icon, color: const Color(0xFF1A73E8), size: 20),
            filled:       true,
            fillColor:    Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF1A73E8), width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text('المحافظة',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF444444))),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _selectedGovernorate,
          isExpanded: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.location_on_outlined,
                color: Color(0xFF1A73E8), size: 20),
            filled:    true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF1A73E8), width: 1.6),
            ),
          ),
          hint: const Text('اختر المحافظة',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          items: _governorates
              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
              .toList(),
          onChanged: (v) => setState(() {
            _selectedGovernorate = v;
            _governorateCtrl.text = v ?? '';
          }),
          validator: (v) =>
              (v == null || v.isEmpty) ? 'المحافظة مطلوبة' : null,
        ),
      ],
    );
  }
}