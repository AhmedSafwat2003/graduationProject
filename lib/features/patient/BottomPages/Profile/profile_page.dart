import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/selectionPage/role_selection_page.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/ContentViewerPage.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/address_mangement_page.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/edit_profile_page.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/payment_methods_page.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/setting_page.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/support_page.dart';
import 'package:graduation_project/features/patient/BottomPages/Profile/transaction_history_page.dart';

// ══════════════════════════════════════════
//  Models
// ══════════════════════════════════════════
class PatientProfile {
  final String id;
  final String ssn;
  final String fullName;
  final String userName;
  final String email;
  final String gender;
  final String? img;
  final String bd;
  final String governorate;
  final String address;
  final String city;
  final String? bloodType;
  final List<PhoneModel> phones;

  PatientProfile({
    required this.id,
    required this.ssn,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    required this.bd,
    required this.governorate,
    required this.address,
    required this.city,
    this.bloodType,
    required this.phones,
  });

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      id:         json['id']         ?? '',
      ssn:        json['ssn']        ?? '',
      fullName:   json['fullName']   ?? '',
      userName:   json['userName']   ?? '',
      email:      json['email']      ?? '',
      gender:     json['gender']     ?? '',
      img:        json['img'],
      bd:         json['bd']         ?? '',
      governorate:json['governorate']?? '',
      address:    json['address']    ?? '',
      city:       json['city']       ?? '',
      bloodType:  json['bloodType'],
      phones: (json['phones'] as List<dynamic>? ?? [])
          .map((p) => PhoneModel.fromJson(p))
          .toList(),
    );
  }
}

class PhoneModel {
  final String id;
  final String phone;
  PhoneModel({required this.id, required this.phone});
  factory PhoneModel.fromJson(Map<String, dynamic> json) =>
      PhoneModel(id: json['id'] ?? '', phone: json['phone'] ?? '');
}

// ══════════════════════════════════════════
//  ProfilePage
// ══════════════════════════════════════════
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with WidgetsBindingObserver {
  bool           _isLoggedIn = false;
  bool           _isLoading  = true;
  bool           _logoutLoading = false;
  PatientProfile? _profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchProfile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _fetchProfile();
  }

  // ── GET /api/Patient/Profile ─────────────────────────────────
  Future<void> _fetchProfile() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final token = await LoginPatientApiService.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() { _isLoggedIn = false; _profile = null; _isLoading = false; });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('https://medix.runasp.net/api/Patient/Profile'),
        headers: {
          'accept':        'text/plain',
          'Authorization': 'Bearer $token',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _profile    = PatientProfile.fromJson(data);
          _isLoggedIn = true;
          _isLoading  = false;
        });
      } else if (response.statusCode == 401) {
        await LoginPatientApiService.logout();
        if (!mounted) return;
        setState(() { _isLoggedIn = false; _profile = null; _isLoading = false; });
      } else {
        setState(() { _isLoggedIn = false; _isLoading = false; });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() { _isLoggedIn = false; _isLoading = false; });
    }
  }

  // ── POST /api/Authentication/LogOut ─────────────────────────
  // يرسل الـ refresh token للـ server ليُبطله، ثم يمسح المحلي
  // ✅ بعد المسح المحلي بيوجّه المستخدم بشكل صريح لصفحة اختيار الدور
  Future<void> _performLogout() async {
    setState(() => _logoutLoading = true);
    try {
      final token        = await LoginPatientApiService.getAccessToken();
      final refreshToken = await LoginPatientApiService.getRefreshToken();

      // ✅ استدعاء API logout أولاً لإبطال الـ refresh token على السيرفر
      if (token != null && token.isNotEmpty &&
          refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final dio = Dio(BaseOptions(
            baseUrl:        'https://medix.runasp.net',
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ));

          await dio.post(
            '/api/Authentication/LogOut',
            data: FormData.fromMap({'RefreshToken': refreshToken}),
            options: Options(
              headers: {
                'accept':        'text/plain',
                'Authorization': 'Bearer $token',
              },
              validateStatus: (s) => s != null && s < 600,
            ),
          );
          // لو فشل الـ request مش مشكلة - بنمسح المحلي في كل الأحوال
        } catch (_) {
          // تجاهل أخطاء شبكة وقت logout
        }
      }
    } finally {
      // ✅ مسح التوكنات المحلية دايمًا بغض النظر عن نتيجة الـ API
      await LoginPatientApiService.logout();
      if (!mounted) return;
      setState(() {
        _logoutLoading = false;
        _isLoggedIn    = false;
        _profile       = null;
      });

      // ✅ التعديل الأساسي: توجيه صريح ومتحكم فيه لصفحة اختيار الدور
      // بدلاً من ترك المستخدم على ProfilePage في وضع "ضيف" أو الاعتماد
      // على أي تحويل تلقائي خارجي قد يكون غير متوقع.
      // pushAndRemoveUntil يفضي الـ navigation stack بالكامل
      // عشان زر الرجوع (back) مش يرجّع المستخدم لصفحات كانت محتاجة auth.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
        (route) => false,
      );
    }
  }

  // ══════════════════════════════════════════
  //  Build
  // ══════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF0165FB)))
            : _isLoggedIn && _profile != null
                ? _buildLoggedInProfile()
                : _buildGuestProfile(),
      ),
    );
  }

  // ══════════════════════════════════════════
  //  Logged-In UI
  // ══════════════════════════════════════════
  Widget _buildLoggedInProfile() {
    final p     = _profile!;
    final phone = p.phones.isNotEmpty ? p.phones.first.phone : '';

    return RefreshIndicator(
      color: const Color(0xFF0165FB),
      onRefresh: _fetchProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _buildHeader(p, phone),
            const SizedBox(height: 16),
            _buildInfoCard(p),
            const SizedBox(height: 8),

            _buildMenuSection(title: 'الحساب', items: [
              _MenuItem(
                icon:  Icons.edit,
                title: 'تعديل بياناتي',
                onTap: () async {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const EditProfilePage()),
                  );
                  if (updated == true) _fetchProfile();
                },
              ),
              _MenuItem(
                icon:     Icons.location_on,
                title:    'تغيير العنوان',
                subtitle: '${p.address}، ${p.city}',
                onTap:    _navigateToAddressManagement,
              ),
            ]),

            _buildMenuSection(title: 'المالية', items: [
              _MenuItem(
                  icon:  Icons.payment,
                  title: 'طرق الدفع',
                  onTap: _navigateToPaymentMethods),
              _MenuItem(
                  icon:  Icons.history,
                  title: 'سجل المعاملات',
                  onTap: _navigateToTransactionHistory),
            ]),

            _buildMenuSection(title: 'عام', items: [
              _MenuItem(
                  icon:  Icons.share,
                  title: 'دعوة الأصدقاء',
                  onTap: _inviteFriends),
              _MenuItem(
                  icon:  Icons.help_outline,
                  title: 'المساعدة والدعم',
                  onTap: _navigateToSupport),
              _MenuItem(
                  icon:  Icons.settings,
                  title: 'الإعدادات',
                  onTap: _navigateToSettings),
            ]),

            _buildMenuSection(title: 'قانوني', items: [
              _MenuItem(
                  icon:  Icons.privacy_tip,
                  title: 'سياسة الخصوصية',
                  onTap: _navigateToPrivacyPolicy),
              _MenuItem(
                  icon:  Icons.description,
                  title: 'الشروط والأحكام',
                  onTap: _navigateToTermsAndConditions),
            ]),

            const SizedBox(height: 16),

            // ── Logout Button ────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton(
                onPressed: _logoutLoading ? null : _showLogoutDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _logoutLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.red, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('تسجيل الخروج',
                              style: GoogleFonts.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          const Icon(Icons.logout),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────
  Widget _buildHeader(PatientProfile p, String phone) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0165FB),
            const Color(0xFF0165FB).withOpacity(0.8),
          ],
          begin: Alignment.topCenter,
          end:   Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Stack(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 47,
                  backgroundImage:
                      (p.img != null && p.img!.isNotEmpty)
                          ? NetworkImage(p.img!)
                          : null,
                  child: (p.img == null || p.img!.isEmpty)
                      ? const Icon(Icons.person,
                          size: 50, color: Color(0xFF0165FB))
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right:  0,
                child: GestureDetector(
                  onTap: () {
                    // TODO: POST /api/user/upload-image
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color:  Colors.white,
                      shape:  BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFF0165FB), width: 2),
                    ),
                    child: const Icon(Icons.camera_alt,
                        size: 18, color: Color(0xFF0165FB)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(p.fullName,
              style: GoogleFonts.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 4),
          Text(p.email,
              style: GoogleFonts.cairo(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9))),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(phone,
                style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.8))),
          ],
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _infoChip(Icons.location_city, '${p.city}، ${p.governorate}'),
                if (p.bloodType != null && p.bloodType!.isNotEmpty)
                  _infoChip(Icons.bloodtype, p.bloodType!),
                _infoChip(
                  p.gender.toLowerCase() == 'male'
                      ? Icons.male : Icons.female,
                  p.gender.toLowerCase() == 'male' ? 'ذكر' : 'أنثى',
                ),
                _infoChip(Icons.cake, _formatDate(p.bd)),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ── Info Card ────────────────────────────────────────────────
  Widget _buildInfoCard(PatientProfile p) {
    return Container(
      margin:  const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color:  Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('بيانات المريض',
              style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600])),
          const Divider(height: 16),
          _infoRow(Icons.badge,     'اسم المستخدم', p.userName),
          _infoRow(Icons.credit_card,'الرقم القومي', p.ssn),
          ...p.phones
              .map((ph) => _infoRow(Icons.phone, 'الهاتف', ph.phone)),
          _infoRow(Icons.location_on, 'العنوان',
              '${p.address}، ${p.city}، ${p.governorate}'),
          _infoRow(Icons.cake, 'تاريخ الميلاد', _formatDate(p.bd)),
          if (p.bloodType != null && p.bloodType!.isNotEmpty)
            _infoRow(Icons.bloodtype, 'فصيلة الدم', p.bloodType!),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────
  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(
                    fontSize: 14, color: Colors.black87)),
          ),
          const SizedBox(width: 8),
          Text('$label:',
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          Icon(icon, size: 18, color: const Color(0xFF0165FB)),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:  Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.cairo(fontSize: 12, color: Colors.white)),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return dateStr;
    }
  }

  // ══════════════════════════════════════════
  //  Guest UI
  // ══════════════════════════════════════════
  Widget _buildGuestProfile() {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.person_outline,
              size: 120,
              color: const Color(0xFF0165FB).withOpacity(0.3)),
          const SizedBox(height: 20),
          Text('مرحباً بك!',
              style: GoogleFonts.cairo(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'سجل دخول للوصول إلى جميع الميزات والخدمات',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 14, color: Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: ElevatedButton(
              onPressed: _navigateToLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0165FB),
                foregroundColor: Colors.white,
                minimumSize:
                    const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: Text('تسجيل الدخول',
                  style: GoogleFonts.cairo(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: OutlinedButton(
              onPressed: _navigateToRegister,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0165FB),
                side: const BorderSide(color: Color(0xFF0165FB)),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('إنشاء حساب جديد',
                  style: GoogleFonts.cairo(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 40),
          _buildMenuSection(title: 'عام', items: [
            _MenuItem(
                icon:  Icons.help_outline,
                title: 'المساعدة والدعم',
                onTap: _navigateToSupport),
          ]),
          _buildMenuSection(title: 'قانوني', items: [
            _MenuItem(
                icon:  Icons.privacy_tip,
                title: 'سياسة الخصوصية',
                onTap: _navigateToPrivacyPolicy),
            _MenuItem(
                icon:  Icons.description,
                title: 'الشروط والأحكام',
                onTap: _navigateToTermsAndConditions),
          ]),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  //  Menu Section Builder
  // ══════════════════════════════════════════
  Widget _buildMenuSection(
      {required String title, required List<_MenuItem> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(title,
              style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600])),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final index  = entry.key;
              final item   = entry.value;
              final isLast = index == items.length - 1;
              return Column(
                children: [
                  ListTile(
                    onTap: item.onTap,
                    leading: Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey[400]),
                    trailing: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0165FB).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(item.icon,
                          color: const Color(0xFF0165FB), size: 22),
                    ),
                    title: Text(item.title,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87)),
                    subtitle: item.subtitle != null
                        ? Text(item.subtitle!,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: Colors.grey[600]))
                        : null,
                  ),
                  if (!isLast)
                    Divider(
                        height: 1,
                        thickness: 1,
                        indent: 16,
                        endIndent: 16,
                        color: Colors.grey[200]),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // ══════════════════════════════════════════
  //  Navigation
  // ══════════════════════════════════════════
  void _navigateToLogin() {
    // Navigator.push(context, MaterialPageRoute(builder: (_) => LoginPage()));
  }

  void _navigateToRegister() {
    // Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterPage()));
  }

  void _navigateToAddressManagement() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddressManagementPage()));

  void _navigateToPaymentMethods() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaymentMethodsPage()));

  void _navigateToTransactionHistory() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TransactionHistoryPage()));

  void _inviteFriends() {
    // TODO: Share.share(message) - share_plus package
  }

  void _navigateToSupport() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const SupportPage()));

  void _navigateToSettings() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const SettingsPage()));

  void _navigateToPrivacyPolicy() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContentViewerPage(
            title:       'سياسة الخصوصية',
            apiEndpoint: '/api/content/privacy-policy',
          ),
        ),
      );

  void _navigateToTermsAndConditions() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContentViewerPage(
            title:       'الشروط والأحكام',
            apiEndpoint: '/api/content/terms-and-conditions',
          ),
        ),
      );

  // ══════════════════════════════════════════
  //  Logout Dialog
  // ══════════════════════════════════════════
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تسجيل الخروج',
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text('هل أنت متأكد من تسجيل الخروج؟',
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // ✅ POST /api/Authentication/LogOut + مسح محلي + توجيه صريح
              await _performLogout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('تسجيل الخروج',
                style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════
//  Menu Item Model
// ══════════════════════════════════════════
class _MenuItem {
  final IconData    icon;
  final String      title;
  final String?     subtitle;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });
}