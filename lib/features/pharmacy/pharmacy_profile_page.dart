import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_api_service.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dashboard_api_service.dart';

class PharmacyProfilePage extends StatefulWidget {
  final String pharmacyId;
  const PharmacyProfilePage({super.key, required this.pharmacyId});

  @override
  State<PharmacyProfilePage> createState() => _PharmacyProfilePageState();
}

class _PharmacyProfilePageState extends State<PharmacyProfilePage> {
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;

  // ✅ بيانات من /api/Pharmacy/profile
  // { id, name, address, phone, governorate, city,
  //   realImg, pharmacyLicense, gender, bd, rattingAverage }
  String _id = '';
  String _name = '';
  String _address = '';
  String _phone = '';
  String _governorate = '';
  String _city = '';
  String _realImg = '';
  String _license = '';
  String _gender = '';
  String _bd = '';
  double _rating = 0;

  // Edit controllers
  late TextEditingController _nameCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _govCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _cityCtrl = TextEditingController();
    _govCtrl = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _govCtrl.dispose();
    super.dispose();
  }

  // ✅ GET /api/Pharmacy/profile — لا يحتاج pharmacyId
  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final r = await PharmacyDashboardApiService.getMyProfile();
    if (!mounted) return;
    if (r['success']) {
      final p = r['data'] as Map<String, dynamic>;
      setState(() {
        _id = p['id'] ?? '';
        _name = p['name'] ?? '';
        _address = p['address'] ?? '';
        _phone = p['phone'] ?? '';
        _governorate = p['governorate'] ?? '';
        _city = p['city'] ?? '';
        _realImg = p['realImg'] ?? '';
        _license = p['pharmacyLicense'] ?? '';
        _gender = p['gender'] ?? '';
        _bd = p['bd'] ?? '';
        _rating = (p['rattingAverage'] ?? 0).toDouble();

        _nameCtrl.text = _name;
        _addressCtrl.text = _address;
        _phoneCtrl.text = _phone;
        _cityCtrl.text = _city;
        _govCtrl.text = _governorate;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      _snack(r['message'], err: true);
    }
  }

  // ✅ PUT /api/Pharmacy/update/{pharmacyId}
  Future<void> _save() async {
    final idToUse = _id.isNotEmpty ? _id : widget.pharmacyId;
    if (idToUse.isEmpty) {
      _snack('تعذّر الحصول على معرّف الصيدلية', err: true);
      return;
    }
    setState(() => _isSaving = true);
    final r = await PharmacyDashboardApiService.updatePharmacy(
      pharmacyId: idToUse,
      name: _nameCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      governorate: _govCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (r['success']) _isEditing = false;
    });
    _snack(r['message'], err: !r['success']);
    if (r['success']) _loadProfile();
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('تسجيل الخروج',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content:
            Text('هل تريد تسجيل الخروج؟', style: GoogleFonts.cairo()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: Colors.grey))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  Text('خروج', style: GoogleFonts.cairo(color: Colors.red))),
        ],
      ),
    );
    if (ok == true && mounted) {
      await PharmacyApiService.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
    }
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: err ? Colors.red : Colors.green,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0165FB),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('الصيدلية',
            style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 20)),
        centerTitle: true,
        actions: [
          if (!_isEditing && !_isLoading)
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () => setState(() => _isEditing = true),
              tooltip: 'تعديل',
            ),
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () {
                setState(() => _isEditing = false);
                _loadProfile();
              },
              tooltip: 'إلغاء',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(color: Color(0xFF0165FB)))
          : RefreshIndicator(
              color: const Color(0xFF0165FB),
              onRefresh: _loadProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // ══ Header ══
                    Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0165FB), Color(0xFF013FC0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      padding:
                          const EdgeInsets.fromLTRB(20, 24, 20, 48),
                      child: Column(
                        children: [
                          // Pharmacy Image
                          CircleAvatar(
                            radius: 58,
                            backgroundColor:
                                Colors.white.withOpacity(0.2),
                            backgroundImage: _realImg.isNotEmpty
                                ? NetworkImage(_realImg)
                                : null,
                            child: _realImg.isEmpty
                                ? const Icon(Icons.store,
                                    color: Colors.white, size: 50)
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _name.isEmpty ? 'الصيدلية' : _name,
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Rating Stars
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ...List.generate(
                                5,
                                (i) => Icon(
                                  i < _rating.floor()
                                      ? Icons.star
                                      : (i < _rating
                                          ? Icons.star_half
                                          : Icons.star_border),
                                  color: Colors.amber,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _rating.toStringAsFixed(1),
                                style: GoogleFonts.cairo(
                                    color: Colors.white70,
                                    fontSize: 14),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ══ Info Card — pulled up ══
                    Transform.translate(
                      offset: const Offset(0, -24),
                      child: Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // ══ Card Header ══
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  if (_isEditing)
                                    SizedBox(
                                      height: 38,
                                      child: ElevatedButton(
                                        onPressed:
                                            _isSaving ? null : _save,
                                        style:
                                            ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF0165FB),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      10)),
                                        ),
                                        child: _isSaving
                                            ? const SizedBox(
                                                height: 16,
                                                width: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                        color:
                                                            Colors.white,
                                                        strokeWidth: 2))
                                            : Text('حفظ',
                                                style: GoogleFonts.cairo(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                      ),
                                    ),
                                  Text(
                                    _isEditing
                                        ? 'تعديل البيانات'
                                        : 'بيانات الصيدلية',
                                    style: GoogleFonts.cairo(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),

                              // ══ Editable Fields ══
                              _editableField(
                                label: 'اسم الصيدلية',
                                icon: Icons.store,
                                ctrl: _nameCtrl,
                                staticVal: _name,
                              ),
                              _editableField(
                                label: 'رقم الهاتف',
                                icon: Icons.phone,
                                ctrl: _phoneCtrl,
                                staticVal: _phone,
                                kb: TextInputType.phone,
                              ),
                              _editableField(
                                label: 'العنوان',
                                icon: Icons.location_on,
                                ctrl: _addressCtrl,
                                staticVal: _address,
                              ),
                              _editableField(
                                label: 'المدينة',
                                icon: Icons.location_city,
                                ctrl: _cityCtrl,
                                staticVal: _city,
                              ),
                              _editableField(
                                label: 'المحافظة',
                                icon: Icons.map,
                                ctrl: _govCtrl,
                                staticVal: _governorate,
                              ),

                              // ══ Read-Only Fields ══
                              const Divider(height: 24),
                              _readOnly(
                                  label: 'رخصة الصيدلية',
                                  value: _license,
                                  icon: Icons.verified_outlined),
                              if (_bd.isNotEmpty && _bd != '0001-01-01')
                                _readOnly(
                                    label: 'تاريخ الميلاد',
                                    value: _bd,
                                    icon: Icons.cake_outlined),
                              if (_gender != null && _gender!.isNotEmpty)
                                _readOnly(
                                    label: 'الجنس',
                                    value: _gender == 'male'
                                        ? 'ذكر'
                                        : 'أنثى',
                                    icon: Icons.person_outline),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ══ Logout Button ══
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: _logout,
                          icon: const Icon(Icons.logout,
                              color: Colors.red),
                          label: Text(
                            'تسجيل الخروج',
                            style: GoogleFonts.cairo(
                              color: Colors.red,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Colors.red, width: 1.5),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _editableField({
    required String label,
    required IconData icon,
    required TextEditingController ctrl,
    required String staticVal,
    TextInputType kb = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          _isEditing
              ? TextField(
                  controller: ctrl,
                  keyboardType: kb,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(fontSize: 15),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: Color(0xFF0165FB), width: 1.5),
                    ),
                    prefixIcon: Icon(icon,
                        size: 18, color: const Color(0xFF0165FB)),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        staticVal.isEmpty ? '—' : staticVal,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.cairo(
                            fontSize: 15,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(icon, size: 18, color: const Color(0xFF0165FB)),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _readOnly(
      {required String label,
      required String value,
      required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value.isEmpty ? '—' : value,
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 18, color: Colors.grey.shade400),
            ],
          ),
        ],
      ),
    );
  }
}