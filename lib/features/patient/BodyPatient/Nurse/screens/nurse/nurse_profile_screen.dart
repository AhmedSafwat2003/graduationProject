import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/nurse/NurseAuthentication/nurse_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/booking_api_service_nurse.dart';
import 'package:graduation_project/features/selectionPage/role_selection_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';
class NurseProfileScreen extends StatefulWidget {
  const NurseProfileScreen({super.key});
  @override
  State<NurseProfileScreen> createState() => _NurseProfileScreenState();
}
class _NurseProfileScreenState extends State<NurseProfileScreen>
    with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  String? _error;
  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    super.initState();
    _load();
  }
  // ✅ GET /api/Nurse/profile
  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await BookingApiServiceNurse.getNurseProfile();
      if (!mounted) return;
      setState(() {
        _profile = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiServiceNurse.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }
  // ✅ FIX: كان بيبعت refresh token ثابت (hardcoded) بدل التوكن الحقيقي
  // المخزن للمستخدم، فكان الـ Logout بيفشل من ناحية السيرفر دايمًا.
  // دلوقتي بناخد الـ refresh token الحقيقي من NurseApiService (هو نفسه
  // اللي بيحفظه وقت تسجيل الدخول)، وبعد كده بنمسح كل بيانات الجلسة
  // (من الـ NurseApiService والـ BookingApiServiceNurse) عشان الجلسة
  // تتقفل فعليًا في الحالتين.
Future<void> _logout() async {
    try {
      final refreshToken = await NurseApiService.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await BookingApiServiceNurse.logout(refreshToken);
      } else {
        await BookingApiServiceNurse.clearSession();
      }
    } catch (_) {
      await BookingApiServiceNurse.clearSession();
    }
    await NurseApiService.logout();
    if (!mounted) return;
    // ✅ بدل ما نرجع لأول Route في الـ Stack (اللي ممكن ميكونش صفحة اختيار الدور)
    // بنمسح الـ Stack كله ونروح مباشرة على RoleSelectionPage
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const RoleSelectionPage()),
      (route) => false,
    );
  }
  // Edit Profile dialog
  Future<void> _editProfile(Map<String, dynamic> p) async {
    final nameCtrl = TextEditingController(text: p['fullName']?.toString() ?? '');
    final userCtrl = TextEditingController(text: p['userName']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: p['email']?.toString() ?? '');
    final govCtrl = TextEditingController(text: p['governorate']?.toString() ?? '');
    final cityCtrl = TextEditingController(text: p['city']?.toString() ?? '');
    final addrCtrl = TextEditingController(text: p['address']?.toString() ?? '');
    
    XFile? pickedFile;
    final ImagePicker picker = ImagePicker();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                top: 24,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تعديل الحساب الشخصي',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.textDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    // Image picker block
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            backgroundImage: pickedFile != null
                                ? FileImage(File(pickedFile!.path))
                                : (p['img'] != null
                                    ? NetworkImage(p['img'].toString())
                                    : null) as ImageProvider?,
                            child: pickedFile == null && p['img'] == null
                                ? const Icon(Icons.person_rounded, size: 50, color: AppColors.primary)
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () async {
                                final file = await picker.pickImage(source: ImageSource.gallery);
                                if (file != null) {
                                  setModalState(() {
                                    pickedFile = file;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(userCtrl, 'اسم المستخدم', Icons.alternate_email_rounded),
                    const SizedBox(height: 12),
                    _buildTextField(emailCtrl, 'البريد الإلكتروني', Icons.email_rounded),
                    const SizedBox(height: 12),
                    _buildTextField(govCtrl, 'المحافظة', Icons.map_rounded),
                    const SizedBox(height: 12),
                    _buildTextField(cityCtrl, 'المدينة', Icons.location_city_rounded),
                    const SizedBox(height: 12),
                    _buildTextField(addrCtrl, 'العنوان بالتفصيل', Icons.home_rounded),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('حفظ التعديلات', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (result == true) {
      setState(() => _isLoading = true);
      try {
        List<int>? imageBytes;
        String? imageName;
        if (pickedFile != null) {
          imageBytes = await pickedFile!.readAsBytes();
          imageName = pickedFile!.name;
        }
        final success = await BookingApiServiceNurse.updateProfile(
          userName: userCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          governorate: govCtrl.text.trim(),
          city: cityCtrl.text.trim(),
          address: addrCtrl.text.trim(),
          imageBytes: imageBytes,
          imageName: imageName,
        );
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تعديل الملف الشخصي بنجاح', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.success,
            ),
          );
          _load();
        } else {
          throw Exception('فشل تحديث البيانات من السيرفر');
        }
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''), style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
  // Edit Price dialog
  Future<void> _editPrice(double currentPrice) async {
    final priceCtrl = TextEditingController(text: currentPrice.toStringAsFixed(0));
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'تعديل سعر الخدمة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'أدخل سعر الخدمة بالساعة (جنية مصري)',
              style: GoogleFonts.cairo(fontSize: 13, color: AppColors.textGrey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey.withOpacity(0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixText: 'جنية',
                suffixStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('تحديث', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
    if (result == true) {
      final newPrice = double.tryParse(priceCtrl.text) ?? 0.0;
      if (newPrice <= 0) return;
      setState(() => _isLoading = true);
      try {
        final success = await BookingApiServiceNurse.updatePrice(newPrice);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تعديل السعر بنجاح', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.success,
            ),
          );
          _load();
        }
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''), style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
  // Change Password dialog
  Future<void> _changePassword() async {
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confPassCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'تغيير كلمة المرور',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(oldPassCtrl, 'كلمة المرور الحالية', Icons.lock_outline, isPassword: true),
              const SizedBox(height: 12),
              _buildTextField(newPassCtrl, 'كلمة المرور الجديدة', Icons.lock_rounded, isPassword: true),
              const SizedBox(height: 12),
              _buildTextField(confPassCtrl, 'تأكيد كلمة المرور الجديدة', Icons.lock_rounded, isPassword: true),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (newPassCtrl.text != confPassCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('كلمة المرور الجديدة غير متطابقة', style: GoogleFonts.cairo()),
                    backgroundColor: AppColors.error,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('تحديث', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
    if (result == true) {
      setState(() => _isLoading = true);
      try {
        final success = await BookingApiServiceNurse.changePassword(
          oldPassCtrl.text,
          newPassCtrl.text,
        );
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تغيير كلمة المرور بنجاح', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''), style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }
  Widget _buildTextField(TextEditingController ctrl, String hint, IconData icon, {bool isPassword = false}) {
    return TextField(
      controller: ctrl,
      obscureText: isPassword,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(color: AppColors.textGrey.withOpacity(0.6), fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
        filled: true,
        fillColor: Colors.grey.withOpacity(0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: _isLoading
            ? const LoadingWidget()
            : _error != null
                ? ErrorState(message: _error!, onRetry: _load)
                : _buildProfile(),
      ),
    );
  }
  Widget _buildProfile() {
    final p = _profile ?? {};
    final fullName = p['fullName']?.toString() ?? '';
    final userName = p['userName']?.toString() ?? '';
    final email = p['email']?.toString() ?? '';
    final phone = p['phone']?.toString() ?? 'غير متوفر';
    final gender = p['gender']?.toString() ?? '';
    final age = p['age']?.toString() ?? '';
    final degree = p['degree']?.toString() ?? 'غير متوفر';
    final experience = p['experence']?.toString() ?? '0';
    final bio = p['bio']?.toString() ?? '';
    final gov = p['governorate']?.toString() ?? '';
    final city = p['city']?.toString() ?? '';
    final address = p['address']?.toString() ?? '';
    final rating = (p['rattingAverage'] as num?)?.toDouble() ?? 0.0;
    final price = (p['pricePerHours'] as num?)?.toDouble() ?? 0.0;
    final imgUrl = p['img']?.toString() ?? '';
    final certImg = p['certification']?.toString() ?? '';
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // AppBar Header
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppColors.primary,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white),
                onPressed: () => _editProfile(p),
                tooltip: 'تعديل الحساب',
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: _logout,
                tooltip: 'تسجيل الخروج',
              ),
            ],
            title: Text(
              'حسابي الشخصي',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeader(fullName, userName, imgUrl, rating, gender),
            ),
          ),
          // Details List
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Bio section
                if (bio.isNotEmpty) ...[
                  _SectionCard(
                    title: 'نبذة عني',
                    icon: Icons.info_outline_rounded,
                    child: Text(
                      bio,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: AppColors.textGrey,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Stats Dashboard
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.star_rounded,
                        label: 'التقييم العام',
                        value: rating > 0 ? rating.toStringAsFixed(1) : 'جديد',
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => _editPrice(price),
                        borderRadius: BorderRadius.circular(16),
                        child: _MiniStat(
                          icon: Icons.payments_rounded,
                          label: 'سعر الساعة',
                          value: price > 0 ? '${price.toStringAsFixed(0)} ج' : 'غير محدد',
                          color: AppColors.success,
                          actionIcon: Icons.edit_rounded,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (age.isNotEmpty)
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.cake_rounded,
                          label: 'العمر',
                          value: '$age سنة',
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                // Personal Info
                _SectionCard(
                  title: 'المعلومات الشخصية',
                  icon: Icons.person_rounded,
                  child: Column(
                    children: [
                      if (email.isNotEmpty)
                        _InfoRow(Icons.email_rounded, 'البريد الإلكتروني', email),
                      _InfoRow(Icons.phone_rounded, 'رقم الهاتف', phone),
                      if (gender.isNotEmpty)
                        _InfoRow(
                          Icons.wc_rounded,
                          'الجنس',
                          gender.toLowerCase() == 'male' ? 'ذكر' : 'أنثى',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Professional Info
                _SectionCard(
                  title: 'المعلومات المهنية',
                  icon: Icons.work_rounded,
                  child: Column(
                    children: [
                      _InfoRow(Icons.school_rounded, 'الدرجة العلمية', degree),
                      _InfoRow(Icons.timeline_rounded, 'سنوات الخبرة', '$experience سنوات'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Location Info
                _SectionCard(
                  title: 'العنوان',
                  icon: Icons.location_on_rounded,
                  child: Column(
                    children: [
                      if (gov.isNotEmpty)
                        _InfoRow(Icons.map_rounded, 'المحافظة', gov),
                      if (city.isNotEmpty)
                        _InfoRow(Icons.location_city_rounded, 'المدينة', city),
                      if (address.isNotEmpty)
                        _InfoRow(Icons.home_rounded, 'العنوان بالتفصيل', address),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Documents / Certificate
                if (certImg.isNotEmpty) ...[
                  _SectionCard(
                    title: 'المستندات والشهادات',
                    icon: Icons.verified_rounded,
                    child: _ImageTile(label: 'شهادة مزاولة المهنة / التخرج', url: certImg),
                  ),
                  const SizedBox(height: 16),
                ],
                // Actions buttons card
                _SectionCard(
                  title: 'إعدادات الحساب والأمان',
                  icon: Icons.settings_rounded,
                  child: Column(
                    children: [
                      ListTile(
                        onTap: _changePassword,
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.vpn_key_rounded, color: AppColors.primary, size: 20),
                        ),
                        title: Text('تغيير كلمة المرور', style: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 14)),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      ),
                      const Divider(height: 24, color: AppColors.divider),
                      ListTile(
                        onTap: _logout,
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                        ),
                        title: Text('تسجيل الخروج', style: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.error)),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.error),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildHeader(String name, String userName, String imgUrl, double rating, String gender) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                  child: imgUrl.isEmpty
                      ? Icon(
                          gender.toLowerCase() == 'female' ? Icons.woman_rounded : Icons.man_rounded,
                          color: Colors.white,
                          size: 44,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  name.isNotEmpty ? name : 'ممرض متعاقد',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '@$userName',
                  style: GoogleFonts.cairo(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// Reusable sub-widgets
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.textGrey,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final IconData? actionIcon;
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.actionIcon,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              if (actionIcon != null) ...[
                const SizedBox(width: 4),
                Icon(actionIcon, color: AppColors.textGrey.withOpacity(0.5), size: 12),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.textDark,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 10,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }
}
class _ImageTile extends StatelessWidget {
  final String label;
  final String url;
  const _ImageTile({
    required this.label,
    required this.url,
  });
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            url,
            height: 180,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 120,
                color: Colors.grey.withOpacity(0.08),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.broken_image_rounded, color: AppColors.textGrey, size: 36),
                    const SizedBox(height: 8),
                    Text('تعذر تحميل الصورة المستند', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textGrey)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}