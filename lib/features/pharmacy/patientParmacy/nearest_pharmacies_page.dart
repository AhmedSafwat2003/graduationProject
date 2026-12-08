// lib/features/patient/pharmacy_finder/nearest_pharmacies_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Pharmacy Authentication/governorate_cities.dart';
import 'patient_pharmacy_api_service.dart';
import 'my_prescriptions_page.dart';
import 'patient_chat_list_page.dart';

// ✅ خريطة: الاسم العربي للمحافظة → كل القيم الإنجليزية الممكنة اللي بيرجعها الـ API
const Map<String, List<String>> _govArToEnValues = {
  'القاهرة':       ['Cairo'],
  'الجيزة':        ['Giza'],
  'الإسكندرية':    ['Alexandria'],
  'القليوبية':     ['Qalyubia'],
  'البحيرة':       ['Beheira'],
  'الغربية':       ['Gharbia'],
  'المنوفية':      ['Monufia', 'Menoufia'],
  'الشرقية':       ['Sharqia'],
  'كفر الشيخ':    ['KafrElSheikh', 'Kafr El Sheikh', 'kafr el sheikh'],
  'دمياط':         ['Damietta'],
  'الدقهلية':      ['Dakahlia'],
  'الفيوم':        ['Faiyum', 'Fayoum'],
  'بني سويف':      ['BeniSuef', 'Beni Suef'],
  'المنيا':        ['Minya'],
  'أسيوط':         ['Asyut'],
  'سوهاج':         ['Sohag'],
  'قنا':           ['Qena'],
  'أسوان':         ['Aswan'],
  'الأقصر':        ['Luxor'],
  'البحر الأحمر':  ['RedSea', 'Red Sea'],
  'جنوب سيناء':    ['SouthSinai', 'South Sinai'],
  'شمال سيناء':    ['NorthSinai', 'North Sinai'],
  'مطروح':         ['Matrouh'],
  'الوادي الجديد': ['NewValley', 'New Valley'],
  'بورسعيد':       ['PortSaid', 'Port Said'],
  'السويس':        ['Suez'],
  'الإسماعيلية':   ['Ismailia'],
};

// ✅ دالة: هل قيمة governate من الـ API تتطابق مع المحافظة العربية المختارة؟
bool _govMatches(String apiValue, String selectedAr) {
  if (selectedAr.isEmpty) return true;
  final possible = _govArToEnValues[selectedAr] ?? [];
  final lower    = apiValue.toLowerCase().trim();
  for (final en in possible) {
    if (lower == en.toLowerCase().trim()) return true;
  }
  return false;
}

class NearestPharmaciesPage extends StatefulWidget {
  const NearestPharmaciesPage({super.key});

  @override
  State<NearestPharmaciesPage> createState() => _NearestPharmaciesPageState();
}

class _NearestPharmaciesPageState extends State<NearestPharmaciesPage> {
  static const Color _primary = Color(0xFF0165FB);

  int _tab = 0;
  final _chatKey = GlobalKey<PatientChatListPageState>();

  List<Map<String, dynamic>> _all      = [];
  List<Map<String, dynamic>> _filtered = [];
  bool   _loadingPharmacies = true;
  String _sortMode   = 'nearest';
  double _radiusKm   = 50;
  String _filterGov  = '';   // اسم عربي للمحافظة المختارة
  String _filterCity = '';   // اسم المدينة المختارة

  double? _lat, _lng;
  String  _patientId = '';

  static const List<(Color, Color)> _avatarColors = [
    (Color(0xFFE8F0FE), Color(0xFF1A56DB)),
    (Color(0xFFE6F4EA), Color(0xFF137333)),
    (Color(0xFFFCE8E6), Color(0xFFC5221F)),
    (Color(0xFFFEF7E0), Color(0xFFB45309)),
    (Color(0xFFF3E8FD), Color(0xFF7B1FA2)),
    (Color(0xFFE8F5E9), Color(0xFF2E7D32)),
    (Color(0xFFE3F2FD), Color(0xFF1565C0)),
    (Color(0xFFFFF3E0), Color(0xFFE65100)),
  ];

  @override
  void initState() {
    super.initState();
    PatientPharmacyApiService.initialize();
    _loadPatientId();
    _getLocationAndLoad();
  }

  Future<void> _loadPatientId() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _patientId = prefs.getString('patient_user_id') ??
            prefs.getString('user_id') ??
            prefs.getString('userId') ??
            '14065d36-792a-4193-ba55-ba307c42cfb3';
      });
    }
  }

  Future<void> _getLocationAndLoad() async {
    try {
      final svcOn = await Geolocator.isLocationServiceEnabled();
      if (!svcOn) { _fallback(); return; }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy:  LocationAccuracy.high,
                timeLimit: Duration(seconds: 10)));
        if (mounted) {
          setState(() { _lat = pos.latitude; _lng = pos.longitude; });
          _loadPharmacies();
        }
      } else {
        _fallback();
      }
    } catch (_) { _fallback(); }
  }

  void _fallback() {
    _lat = 30.0444; _lng = 31.2357;
    _loadPharmacies();
  }

  Future<void> _loadPharmacies() async {
    if (!mounted) return;
    setState(() => _loadingPharmacies = true);
    final list = await PatientPharmacyApiService.getNearestPharmacies(
        latitude: _lat!, longitude: _lng!, radius: _radiusKm);
    if (!mounted) return;
    setState(() { _all = list; _loadingPharmacies = false; });
    _applyFilter();
  }

  // ══════════════════════════════════════════════════
  // ✅ الفلتر الصح — يستخدم _govMatches لمقارنة المحافظة
  // ══════════════════════════════════════════════════
  void _applyFilter() {
    var data = List<Map<String, dynamic>>.from(_all);

    // ✅ فلتر المحافظة
    if (_filterGov.isNotEmpty) {
      data = data.where((p) {
        final apiGov = (p['governate'] ?? '').toString();
        return _govMatches(apiGov, _filterGov);
      }).toList();
    }

    // ✅ فلتر المدينة — مقارنة مرنة (عربي/إنجليزي)
    if (_filterCity.isNotEmpty) {
      data = data.where((p) {
        final apiCity = (p['city'] ?? '').toString().trim();
        return _cityMatches(apiCity, _filterCity);
      }).toList();
    }

    // ✅ الترتيب — rate موجودة مباشرة في كل pharmacy من الـ API
    if (_sortMode == 'nearest') {
      data.sort((a, b) =>
          (a['distance'] as num? ?? 9999)
              .compareTo(b['distance'] as num? ?? 9999));
    } else {
      // ✅ ترتيب من الأعلى تقييماً — نستخدم 'rate' مباشرة
      data.sort((a, b) {
        final aRate = (a['rate'] as num?)?.toDouble() ?? 0.0;
        final bRate = (b['rate'] as num?)?.toDouble() ?? 0.0;
        return bRate.compareTo(aRate); // تنازلي
      });
    }

    if (mounted) setState(() => _filtered = data);
  }

  // ✅ مقارنة مرنة للمدينة (عربي أو إنجليزي)
  bool _cityMatches(String apiCity, String filterCity) {
    if (apiCity.isEmpty || filterCity.isEmpty) return false;
    final a = apiCity.trim().toLowerCase();
    final f = filterCity.trim().toLowerCase();
    if (a == f) return true;
    if (a.contains(f) || f.contains(a)) return true;
    return false;
  }

  String _pharmacyId(Map<String, dynamic> p) =>
      (p['pharmacyId'] ?? p['id'] ?? '').toString();

  Future<void> _openChatWith(
      String pharmacyId, String pharmacyName, String? imgUrl) async {
    setState(() => _tab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatKey.currentState?.openOrCreateChat(
          pharmacyId, pharmacyName, pharmacyImage: imgUrl);
    });
  }

  Future<void> _showPrescSheet(
      String pharmacyId, String pharmacyName) async {
    final notesCtrl = TextEditingController();
    File? image;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 16, right: 16, top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('إرسال روشتة لـ $pharmacyName',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final p = await ImagePicker().pickImage(
                      source: ImageSource.gallery, imageQuality: 80);
                  if (p != null) setS(() => image = File(p.path));
                },
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: image != null
                            ? _primary : Colors.grey.shade300,
                        width: image != null ? 2 : 1),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: image != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(image!, fit: BoxFit.cover))
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.upload_file,
                                size: 36, color: Colors.grey),
                            const SizedBox(height: 6),
                            Text('اضغط لاختيار صورة الروشتة',
                                style: GoogleFonts.cairo(
                                    color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller:    notesCtrl,
                textDirection: TextDirection.rtl,
                style:         GoogleFonts.cairo(),
                decoration: InputDecoration(
                  hintText:  'ملاحظات (اختياري)',
                  hintStyle: GoogleFonts.cairo(color: Colors.grey),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: image == null
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        final res =
                            await PatientPharmacyApiService.sendPrescription(
                          pharmacyId:      pharmacyId,
                          patientId:       _patientId,
                          prescriptionImg: image!,
                          notes:           notesCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                            res['success'] == true
                                ? '✅ تم إرسال الروشتة بنجاح!'
                                : '❌ ${res['message']}',
                            style: GoogleFonts.cairo()),
                          backgroundColor: res['success'] == true
                              ? Colors.green : Colors.red,
                        ));
                      },
                child: Text('إرسال الروشتة',
                    style: GoogleFonts.cairo(
                        color:      Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize:   15)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      }),
    );
  }

  Future<void> _showRatingSheet(
      String pharmacyId, String pharmacyName) async {
    int stars = 0;
    final commentCtrl = TextEditingController();
    const ratingMap = {
      1: 'One', 2: 'Two', 3: 'Three', 4: 'Four', 5: 'Five'
    };

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 16, right: 16, top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('تقييم $pharmacyName',
                  style: GoogleFonts.cairo(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    5,
                    (i) => GestureDetector(
                          onTap: () => setS(() => stars = i + 1),
                          child: Icon(
                            i < stars ? Icons.star : Icons.star_border,
                            color: Colors.amber, size: 38),
                        )),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller:    commentCtrl,
                textDirection: TextDirection.rtl,
                style:         GoogleFonts.cairo(),
                decoration: InputDecoration(
                  hintText:  'تعليق (اختياري)',
                  hintStyle: GoogleFonts.cairo(color: Colors.grey),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: stars == 0
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          final res =
                              await PatientPharmacyApiService.makeRating(
                            targetId: pharmacyId,
                            rating:   ratingMap[stars]!,
                            comment:  commentCtrl.text.trim(),
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(
                              res['success'] == true
                                  ? '✅ تم حفظ التقييم!'
                                  : '❌ ${res['message']}',
                              style: GoogleFonts.cairo()),
                            backgroundColor: res['success'] == true
                                ? Colors.green : Colors.red,
                          ));
                        },
                  child: Text('إرسال التقييم',
                      style: GoogleFonts.cairo(
                          color:      Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize:   15)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      }),
    );
  }

  // ════════════════════════════
  // BUILD
  // ════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildTabBar(),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _buildPharmaciesTab(),
                MyPrescriptionsPage(patientId: _patientId),
                PatientChatListPage(key: _chatKey),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      child: Row(
        children: [
          _tabItem(0, Icons.store_outlined,            'الصيدليات'),
          _tabItem(1, Icons.medical_services_outlined, 'روشتاتي'),
          _tabItem(2, Icons.chat_bubble_outline,       'شات'),
        ],
      ),
    );
  }

  Widget _tabItem(int idx, IconData icon, String label) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? _primary : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: active ? _primary : Colors.grey),
              const SizedBox(width: 5),
              Text(label,
                  style: GoogleFonts.cairo(
                      fontSize:   14,
                      color:      active ? _primary : Colors.grey,
                      fontWeight: active
                          ? FontWeight.w600 : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════
  // PHARMACIES TAB
  // ════════════════════════════
  Widget _buildPharmaciesTab() {
    // ✅ المدن المتاحة للمحافظة المختارة
    final cities = _filterGov.isEmpty
        ? <String>[]
        : GovernorateCities.citiesFor(_filterGov);

    return RefreshIndicator(
      onRefresh: _loadPharmacies,
      color: _primary,
      child: ListView(
        children: [
          // ── Sort chips ──
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _chip('📍 الأقرب',         'nearest'),
                const SizedBox(width: 7),
                _chip('⭐ الأعلى تقييماً', 'rating'),
              ],
            ),
          ),

          // ── Radius slider ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Text('نطاق البحث:',
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: Colors.grey)),
                Expanded(
                  child: Slider(
                    value:       _radiusKm,
                    min:         1,
                    max:         1000,
                    divisions:   999,
                    activeColor: _primary,
                    onChanged:   (v) => setState(() => _radiusKm = v),
                    onChangeEnd: (_) => _loadPharmacies(),
                  ),
                ),
                Text('${_radiusKm.round()} كم',
                    style: GoogleFonts.cairo(
                        fontSize:   13,
                        color:      _primary,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),

          // ── ✅ فلتر المحافظة (كل المحافظات من GovernorateCities) ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(
              children: [
                Text('المحافظة:',
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: Colors.grey)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value:      _filterGov.isEmpty ? null : _filterGov,
                      isExpanded: true,
                      hint: Text('كل المحافظات',
                          style: GoogleFonts.cairo(fontSize: 13)),
                      style: GoogleFonts.cairo(
                          fontSize: 13, color: Colors.black87),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text('كل المحافظات',
                              style: GoogleFonts.cairo(fontSize: 13))),
                        // ✅ كل المحافظات من GovernorateCities
                        ...GovernorateCities
                            .citiesByGovernorateName.keys
                            .map((gov) => DropdownMenuItem(
                                  value: gov,
                                  child: Text(gov,
                                      style: GoogleFonts.cairo(
                                          fontSize: 13)),
                                )),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _filterGov  = v ?? '';
                          _filterCity = ''; // ✅ إعادة ضبط المدينة
                        });
                        _applyFilter();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── ✅ فلتر المدينة (يظهر فقط لو اختار محافظة وعندها مدن) ──
          if (_filterGov.isNotEmpty && cities.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Row(
                children: [
                  Text('المدينة:',
                      style: GoogleFonts.cairo(
                          fontSize: 13, color: Colors.grey)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value:      _filterCity.isEmpty ? null : _filterCity,
                        isExpanded: true,
                        hint: Text('كل المدن',
                            style: GoogleFonts.cairo(fontSize: 13)),
                        style: GoogleFonts.cairo(
                            fontSize: 13, color: Colors.black87),
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text('كل المدن',
                                style: GoogleFonts.cairo(fontSize: 13))),
                          ...cities.map((city) => DropdownMenuItem(
                                value: city,
                                child: Text(city,
                                    style: GoogleFonts.cairo(fontSize: 13)),
                              )),
                        ],
                        onChanged: (v) {
                          setState(() => _filterCity = v ?? '');
                          _applyFilter();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Count ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
            child: Text(
              _loadingPharmacies
                  ? 'جاري التحميل...'
                  : '${_filtered.length} صيدلية قريبة',
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey),
            ),
          ),

          // ── List ──
          if (_loadingPharmacies)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator(color: _primary)),
            )
          else if (_filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  const Icon(Icons.store_outlined,
                      size: 50, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text('لا توجد صيدليات في هذا النطاق',
                      style: GoogleFonts.cairo(
                          color: Colors.grey, fontSize: 14)),
                ],
              ),
            )
          else
            ...List.generate(
                _filtered.length, (i) => _pharmacyCard(_filtered[i])),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _chip(String label, String mode) {
    final active = _sortMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() => _sortMode = mode);
        _applyFilter();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color:        active ? _primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? _primary : Colors.grey.shade300),
        ),
        child: Text(label,
            style: GoogleFonts.cairo(
                fontSize:   13,
                color:      active ? Colors.white : Colors.grey.shade600,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }

  // ════════════════════════════
  // PHARMACY CARD
  // ════════════════════════════
  Widget _pharmacyCard(Map<String, dynamic> p) {
    final pharmacyId = _pharmacyId(p);
    final name       = (p['pharmacyName'] ?? p['name'] ?? 'صيدلية').toString();
    final address    = (p['address']      ?? '').toString();
    final phone      = (p['phone']        ?? '').toString();
    final distance   = p['distance'] as num?;

    // ✅ الصورة من الـ API مباشرة
    final imgUrl     = (p['pharmacyImage'] ?? '').toString();

    // ✅ التقييم من الـ API مباشرة
    final rating     = (p['rate'] as num?)?.toDouble() ?? 0.0;

    // ✅ المحافظة والمدينة من الـ API
    final apiGov  = (p['governate'] ?? '').toString();
    final apiCity = (p['city']      ?? '').toString();

    // ✅ عرض المحافظة بالعربي لو موجودة في الخريطة
    String govDisplay = '';
    for (final entry in _govArToEnValues.entries) {
      final possible = entry.value.map((e) => e.toLowerCase()).toList();
      if (possible.contains(apiGov.toLowerCase().trim())) {
        govDisplay = entry.key;
        break;
      }
    }
    if (govDisplay.isEmpty) govDisplay = apiGov;

    final locationText = [
      if (apiCity.isNotEmpty)  apiCity,
      if (govDisplay.isNotEmpty) govDisplay,
    ].join('، ');

    // ✅ المسافة بالكيلو أو متر
    final distanceStr = distance == null
        ? ''
        : distance < 1
            ? '${(distance * 1000).round()} م'
            : '${distance.toStringAsFixed(1)} كم';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset:     const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ صورة الصيدلية الحقيقية أو الأحرف الأولى
                _buildAvatar(imgUrl, name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: GoogleFonts.cairo(
                              fontSize:   15,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      if (address.isNotEmpty)
                        _meta(Icons.location_on_outlined, address),
                      if (locationText.isNotEmpty)
                        _meta(Icons.map_outlined, locationText),
                      if (phone.isNotEmpty)
                        _meta(Icons.phone_outlined, phone),
                      if (distanceStr.isNotEmpty)
                        _meta(Icons.directions_walk_outlined, distanceStr,
                            color: _primary),
                    ],
                  ),
                ),
                // ✅ Rating badge
                if (rating > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color:        const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star,
                            size: 13, color: Colors.amber),
                        const SizedBox(width: 3),
                        Text(rating.toStringAsFixed(1),
                            style: GoogleFonts.cairo(
                                fontSize:   12,
                                color:      Colors.amber.shade800,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // ── Buttons ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 13),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      elevation: 0,
                    ),
                    icon:  const Icon(Icons.upload_file,
                        size: 16, color: Colors.white),
                    label: Text('إرسال روشتة',
                        style: GoogleFonts.cairo(
                            fontSize:   13,
                            color:      Colors.white,
                            fontWeight: FontWeight.w600)),
                    onPressed: pharmacyId.isEmpty
                        ? null
                        : () => _showPrescSheet(pharmacyId, name),
                  ),
                ),
                const SizedBox(width: 7),
                _iconBtn(Icons.chat_bubble_outline,
                    pharmacyId.isEmpty
                        ? null
                        : () => _openChatWith(
                            pharmacyId, name,
                            imgUrl.isNotEmpty ? imgUrl : null)),
                const SizedBox(width: 7),
                _iconBtn(Icons.star_border,
                    pharmacyId.isEmpty
                        ? null
                        : () => _showRatingSheet(pharmacyId, name)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String? imgUrl, String name) {
    final hasImg = imgUrl != null && imgUrl.isNotEmpty;
    if (hasImg) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imgUrl,
          width: 54, height: 54, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initialsAvatar(name),
        ),
      );
    }
    return _initialsAvatar(name);
  }

  Widget _initialsAvatar(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    String letters;
    if (words.length >= 2 &&
        words[0].isNotEmpty && words[1].isNotEmpty) {
      letters = '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (name.length >= 2) {
      letters = name.substring(0, 2).toUpperCase();
    } else {
      letters = name.isNotEmpty ? name[0].toUpperCase() : 'ص';
    }
    final colorIndex =
        name.codeUnits.fold(0, (a, b) => a + b) % _avatarColors.length;
    final colors = _avatarColors[colorIndex];
    return Container(
      width:  54,
      height: 54,
      decoration: BoxDecoration(
          color:        colors.$1,
          borderRadius: BorderRadius.circular(12)),
      alignment: Alignment.center,
      child: Text(letters,
          style: GoogleFonts.cairo(
              fontSize:   18,
              fontWeight: FontWeight.w700,
              color:      colors.$2)),
    );
  }

  Widget _meta(IconData icon, String text, {Color? color}) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          Icon(icon, size: 13, color: color ?? Colors.grey),
          const SizedBox(width: 3),
          Expanded(
            child: Text(text,
                style: GoogleFonts.cairo(
                    fontSize: 12, color: color ?? Colors.grey),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ]),
      );

  Widget _iconBtn(IconData icon, VoidCallback? onTap) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9)),
          padding:     const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          minimumSize: Size.zero,
        ),
        onPressed: onTap,
        child: Icon(icon, size: 17, color: Colors.grey.shade600),
      );
}