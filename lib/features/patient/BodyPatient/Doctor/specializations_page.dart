// lib/features/patient/BodyPatient/Doctor/specializations_page.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/booking_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/doctor_profile_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

// ══════════════════════════════════════════════════════════════════
// GOVERNORATES & CITIES DATA CLASS
// ══════════════════════════════════════════════════════════════════
class GovernorateCities {
  static const Map<String, List<String>> data = {
    '1':  ['القاهرة','مدينة نصر','حلوان','مصر الجديدة','شبرا','المعادي','عين شمس','المطرية','الزيتون','التجمع الخامس','الرحاب','مدينتي','القاهرة الجديدة','السلام','المرج','بدر','الأميرية','الوايلي','روض الفرج','شبرا مصر','الزاوية الحمراء','الخليفة','الدرب الأحمر'],
    '2':  ['الجيزة','الهرم','6 أكتوبر','الشيخ زايد','العمرانية','فيصل','بولاق الدكرور','الدقي','المهندسين','الوراق','كرداسة','أبو النمرس','الحوامدية','البدرشين','العياط','أطفيح','الصف','المنيب','إمبابة','أوسيم','كفر غطاطي','منشأة القناطر'],
    '3':  ['الإسكندرية','سيدي جابر','المنتزه','العجمي','محرم بك','باب شرق','العامرية','برج العرب','المعموره','الرمل','لوران','كليوباترا','سيدي بشر','أبو قير','الدخيلة','الورديان','المكس'],
    '4':  ['القليوبية','بنها','قليوب','شبرا الخيمة','القناطر الخيرية','طوخ','الخانكة','كفر شكر','الخصوص','أبو زعبل','قها','العبور','بياض العرب'],
    '5':  ['البحيرة','دمنهور','كفر الدوار','رشيد','إيتاي البارود','أبو حمص','الدلنجات','شبراخيت','أبو المطامير','المحمودية','الرحمانية','حوش عيسى','كوم حمادة','بدر','وادي النطرون','النوبارية','أبو النجا','البرلس'],
    '6':  ['الغربية','طنطا','المحلة الكبرى','زفتى','السنطة','قطور','بسيون','سمنود','كفر الزيات','الباجور'],
    '7':  ['المنوفية','شبين الكوم','مينوف','أشمون','السادات','قويسنا','بركة السبع','تلا','الباجور','الشهداء','سرس الليان'],
    '8':  ['الشرقية','الزقازيق','العاشر من رمضان','بلبيس','منيا القمح','أبو كبير','فاقوس','ديرب نجم','كفر صقر','أبو حماد','القنايات','صان الحجر','ههيا','أولاد صقر'],
    '9':  ['كفر الشيخ','دسوق','فوه','بلطيم','المطرية','سيدي سالم','الحامول','الرياض','مطوبس','قلين','برج البرلس','سيدي غازي'],
    '10': ['دمياط','رأس البر','فارسكور','الزرقا','كفر سعد','عزبة البرج','السرو','الروضة','كفر البطيخ'],
    '11': ['الدقهلية','المنصورة','طلخا','ميت غمر','أجا','المنزلة','السنبلاوين','دكرنس','بلقاس','شربين','منية النصر','تمي الأمديد','نبروه','بني عبيد','ميت سلسيل'],
    '12': ['الفيوم','سنورس','إطسا','يوسف الصديق','طامية','أبشواي','الحادقة'],
    '13': ['بني سويف','ناصر','إهناسيا','ببا','الفشن','سمسطا','الواسطى','أبو صير'],
    '14': ['المنيا','ملوي','سمالوط','بني مزار','مغاغة','أبو قرقاص','العدوة','دير مواس','المنيا الجديدة'],
    '15': ['أسيوط','ديروط','منفلوط','القوصية','أبنوب','أبو تيج','الغنايم','ساحل سليم','البداري','صدفا','أسيوط الجديدة'],
    '16': ['سوهاج','أخميم','جرجا','دار السلام','المراغة','طما','طهطا','البلينا','المنشاه','ساقلتة','جهينة'],
    '17': ['قنا','نجع حمادي','قوص','دشنا','أبو تشت','فرشوط','الوقف','قفط','نقادة'],
    '18': ['أسوان','كوم أمبو','إدفو','نصر النوبة','دراو','أبو سمبل','كلابشة'],
    '19': ['الأقصر','إسنا','أرمنت','الطود','القرنة','البياضية'],
    '20': ['البحر الأحمر','الغردقة','سفاجا','القصير','مرسى علم','رأس غارب','الشلاتين'],
    '21': ['جنوب سيناء','شرم الشيخ','دهب','طابا','نويبع','سانت كاترين','رأس سدر','أبو رديس','أبو زنيمة'],
    '22': ['شمال سيناء','العريش','رفح','بئر العبد','الشيخ زويد','نخل','حسنة'],
    '23': ['مطروح','مرسى مطروح','سيوة','سيدي براني','الضبعة','السلوم','العلمين'],
    '24': ['الوادي الجديد','الخارجة','الداخلة','الفرافرة','بريس','موط'],
    '25': ['بورسعيد','بورفؤاد','الزهور','الشرق','الغرب','الجنوب','المناخ'],
    '26': ['السويس','الجناين','عتاقة','الأربعين','فيصل'],
    '27': ['الإسماعيلية','فايد','القنطرة','أبو صوير','التل الكبير','القنطرة غرب','القصاصين'],
  };

  static const Map<String, String> displayNames = {
    '1':'القاهرة','2':'الجيزة','3':'الإسكندرية','4':'القليوبية',
    '5':'البحيرة','6':'الغربية','7':'المنوفية','8':'الشرقية',
    '9':'كفر الشيخ','10':'دمياط','11':'الدقهلية','12':'الفيوم',
    '13':'بني سويف','14':'المنيا','15':'أسيوط','16':'سوهاج',
    '17':'قنا','18':'أسوان','19':'الأقصر','20':'البحر الأحمر',
    '21':'جنوب سيناء','22':'شمال سيناء','23':'مطروح',
    '24':'الوادي الجديد','25':'بورسعيد','26':'السويس','27':'الإسماعيلية',
  };

  static const Map<String, String> englishNames = {
    '1': 'Cairo',        '2': 'Giza',          '3': 'Alexandria',
    '4': 'Qalyubia',     '5': 'Beheira',        '6': 'Gharbia',
    '7': 'Menoufia',     '8': 'Sharqia',        '9': 'KafrElSheikh',
    '10': 'Damietta',    '11': 'Dakahlia',      '12': 'Fayoum',
    '13': 'BeniSuef',    '14': 'Minya',         '15': 'Assiut',
    '16': 'Sohag',       '17': 'Qena',          '18': 'Aswan',
    '19': 'Luxor',       '20': 'RedSea',        '21': 'SouthSinai',
    '22': 'NorthSinai',  '23': 'Matrouh',       '24': 'NewValley',
    '25': 'PortSaid',    '26': 'Suez',          '27': 'Ismailia',
  };

  static const Map<String, Map<String, double>> coordinates = {
    '1': {'lat': 30.0444, 'lng': 31.2357},
    '2': {'lat': 30.0131, 'lng': 31.2089},
    '3': {'lat': 31.2001, 'lng': 29.9187},
    '4': {'lat': 30.4591, 'lng': 31.1786},
    '5': {'lat': 31.0425, 'lng': 30.4682},
    '6': {'lat': 30.7865, 'lng': 31.0004},
    '7': {'lat': 30.5630, 'lng': 31.0184},
    '8': {'lat': 30.5877, 'lng': 31.5020},
    '9': {'lat': 31.1107, 'lng': 30.9388},
    '10': {'lat': 31.4175, 'lng': 31.8144},
    '11': {'lat': 31.0409, 'lng': 31.3785},
    '12': {'lat': 29.3094, 'lng': 30.8418},
    '13': {'lat': 29.0746, 'lng': 31.0979},
    '14': {'lat': 28.1099, 'lng': 30.7503},
    '15': {'lat': 27.1810, 'lng': 31.1837},
    '16': {'lat': 26.5590, 'lng': 31.6957},
    '17': {'lat': 26.1551, 'lng': 32.7160},
    '18': {'lat': 24.0889, 'lng': 32.8998},
    '19': {'lat': 25.6872, 'lng': 32.6396},
    '20': {'lat': 27.2579, 'lng': 33.8116},
    '21': {'lat': 28.5383, 'lng': 33.8672},
    '22': {'lat': 31.1325, 'lng': 33.7984},
    '23': {'lat': 31.3543, 'lng': 27.2373},
    '24': {'lat': 25.4390, 'lng': 30.5585},
    '25': {'lat': 31.2653, 'lng': 32.3019},
    '26': {'lat': 29.9668, 'lng': 32.5498},
    '27': {'lat': 30.6017, 'lng': 32.2654},
  };
}

// ══════════════════════════════════════════════════════════════════
// SPECIALIZATIONS PAGE
// ══════════════════════════════════════════════════════════════════
class SpecializationsPage extends StatefulWidget {
  const SpecializationsPage({super.key});
  @override
  State<SpecializationsPage> createState() => _SpecializationsPageState();
}

class _SpecializationsPageState extends State<SpecializationsPage> {
  static const Color _primary = Color(0xFF0165FB);

  List<SpecializationModel> _specs         = [];
  List<SpecializationModel> _filteredSpecs = [];
  bool    _loading = true;
  String? _error;

  final TextEditingController _searchController = TextEditingController();

  static const Map<String, String> _translationMap = {};

  String _cleanName(String raw) {
    final withSpaces = raw.replaceAll('_', ' ').trim();
    final lower      = withSpaces.toLowerCase();
    return _translationMap[raw.toLowerCase()] ??
           _translationMap[lower] ??
           withSpaces;
  }

  static const Map<String, String> _imageMap = {
    'أمراض القلب':     'images/cardiology.png',
    'العظام':          'images/orthopedics.png',
    'أطفال':           'images/pediatrics.png',
    'الجلدية':         'images/dermatology.png',
    'المخ والأعصاب':   'images/neurology.png',
    'العيون':          'images/ophthalmology.png',
    'الأسنان':         'images/dentistry.png',
    'الباطنة':         'images/internal medicine.png',
    'النساء والتوليد': 'images/obstetrics & gynecology.png',
    'نساء وتوليد':     'images/obstetrics & gynecology.png',
    'الجراحة':         'images/general surgery.png',
    'أنف وأذن وحنجرة': 'images/otolaryngology (ent).png',
    'العلاج الطبيعي':  'images/physical therapy.png',
  };

  static const String _fallbackImage = 'images/343.png';

  static const Map<String, String> _descMap = {
    'أمراض القلب':     'تشخيص وعلاج أمراض القلب والأوعية الدموية',
    'العظام':          'علاج إصابات وأمراض العظام والمفاصل والعمود الفقري',
    'أطفال':           'رعاية صحة الأطفال من الولادة حتى سن المراهقة',
    'الجلدية':         'تشخيص وعلاج أمراض الجلد والشعر والأظافر',
    'المخ والأعصاب':   'تشخيص وعلاج أمراض الجهاز العصبي',
    'العيون':          'رعاية صحة العيون وتصحيح الإبصار وعلاج الأمراض',
    'الأسنان':         'الوقاية من أمراض الأسنان واللثة وعلاجها',
    'الباطنة':         'تشخيص وعلاج أمراض الأعضاء الداخلية',
    'النساء والتوليد': 'رعاية صحة المرأة والحمل والولادة',
    'نساء وتوليد':     'رعاية صحة المرأة والحمل والولادة',
    'جراحة عامة':      'إجراء العمليات الجراحية العامة والطارئة',
    'أنف وأذن وحنجرة': 'تشخيص وعلاج أمراض الأنف والأذن والحنجرة',
    'العلاج الطبيعي':  'إعادة التأهيل الحركي وعلاج الإصابات الجسدية',
    'جراحة نفسية':     'تشخيص وعلاج الاضطرابات النفسية والعقلية',
    'الجراحة':         'تشخيص وعلاج الحالات التي تتطلب تدخلاً جراحياً',
    'الطب النفسي':     'تشخيص وعلاج الاضطرابات النفسية والعقلية',
    'المسالك البولية': 'تشخيص وعلاج أمراض المسالك البولية والكلى',
    'الغدد الصماء':    'تشخيص وعلاج اضطرابات الغدد الصماء والسكري',
    'الجهاز الهضمي':   'تشخيص وعلاج أمراض المعدة والأمعاء والكبد',
    'أمراض الصدر':     'تشخيص وعلاج أمراض الجهاز التنفسي',
    'الروماتيزم':      'تشخيص وعلاج أمراض المفاصل والأنسجة الضامة',
    'أمراض الكلى':     'تشخيص وعلاج أمراض وفشل الكلى',
    'الأورام':         'تشخيص وعلاج الأورام والسرطانات',
    'أمراض الدم':      'تشخيص وعلاج اضطرابات الدم',
    'الأشعة':          'تشخيص الأمراض بالتصوير الطبي',
    'الجراحة التجميلية': 'إجراء العمليات الجراحية التجميلية والترميمية',
    'طب الأسرة':       'الرعاية الصحية الأولية للأسرة بجميع أفرادها',
    'طب الطوارئ':      'التعامل مع الحالات الطارئة والإسعافية',
  };

  static const List<Color> _accents = [
    Color(0xFF0165FB), Color(0xFFE53935), Color(0xFF43A047),
    Color(0xFFFFA000), Color(0xFF8E24AA), Color(0xFF00897B),
    Color(0xFFF4511E), Color(0xFF039BE5), Color(0xFFD81B60),
    Color(0xFF558B2F), Color(0xFFEF6C00), Color(0xFF3949AB),
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _filteredSpecs = query.isEmpty
          ? _specs
          : _specs.where((s) =>
              _cleanName(s.name).toLowerCase().contains(query) ||
              s.name.toLowerCase().contains(query)
            ).toList();
    });
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final specs = await MedixApiService.getSpecializations();
      if (mounted) setState(() {
        _specs         = specs;
        _filteredSpecs = specs;
        _loading       = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _error   = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _getImage(String name) {
    final cleaned = _cleanName(name);
    return _imageMap[cleaned] ?? _imageMap[name] ?? _fallbackImage;
  }

  String _getDesc(String name) {
    final cleaned = _cleanName(name);
    return _descMap[cleaned] ?? _descMap[name] ?? 'تخصص طبي متاح';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF5F7FA),
    appBar: AppBar(
      elevation:       0,
      backgroundColor: _primary,
      centerTitle:     true,
      leading: IconButton(
        icon:      const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text('التخصصات الطبية',
          style: GoogleFonts.cairo(
              fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
    ),
    body: _buildBody(),
  );

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: Color(0xFF0165FB)));
    if (_error != null) return _ErrView(msg: _error!, onRetry: _load);
    if (_specs.isEmpty) return Center(child: Text('لا توجد تخصصات', style: GoogleFonts.cairo()));

    return Column(children: [
      Container(
        color:   Colors.white,
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _searchController,
          textAlign:  TextAlign.right,
          style:      GoogleFonts.cairo(fontSize: 16),
          decoration: InputDecoration(
            hintText:   'ابحث عن تخصص طبي...',
            hintStyle:  GoogleFonts.cairo(color: Colors.grey[400], fontSize: 16),
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon:      const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
            filled:    true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:   BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
      if (_searchController.text.isNotEmpty)
        Container(
          padding:   const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          alignment: Alignment.centerRight,
          child: Text('تم العثور على ${_filteredSpecs.length} تخصص',
              style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600])),
        ),
      Expanded(
        child: _filteredSpecs.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
                padding:     const EdgeInsets.all(16),
                itemCount:   _filteredSpecs.length,
                itemBuilder: (ctx, i) {
                  final ci = _specs.indexOf(_filteredSpecs[i]) % _accents.length;
                  final displayName = _cleanName(_filteredSpecs[i].name);
                  return _SpecCard(
                    spec:        _filteredSpecs[i],
                    displayName: displayName,
                    imagePath:   _getImage(_filteredSpecs[i].name),
                    description: _getDesc(_filteredSpecs[i].name),
                    accentColor: _accents[ci],
                    onTap: () => Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => DoctorsListPage(
                          spec:        _filteredSpecs[i],
                          displayName: displayName,
                          accentColor: _accents[ci],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _buildEmptyState() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
      const SizedBox(height: 16),
      Text('لا توجد نتائج',
          style: GoogleFonts.cairo(
              fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[600])),
      const SizedBox(height: 8),
      Text('حاول البحث بكلمات مختلفة',
          style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[500])),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════════
// DOCTORS LIST PAGE
// ══════════════════════════════════════════════════════════════════
class DoctorsListPage extends StatefulWidget {
  final SpecializationModel spec;
  final String?             displayName;
  final Color               accentColor;
  const DoctorsListPage({
    super.key,
    required this.spec,
    this.displayName,
    required this.accentColor,
  });
  @override
  State<DoctorsListPage> createState() => _DoctorsListPageState();
}

class _DoctorsListPageState extends State<DoctorsListPage> {
  List<DoctorModel> _doctors = [];
  bool    _loading = true;
  String? _error;

  String _selectedFilter = 'الأقرب';

  Position? _currentPosition;
  bool _isLocationActive = false;

  double _radius = 15.0;

  bool _showGovernorateOnly = false;
  String? _selectedGovernorateKey;
  String? _selectedCity;

  final Map<String, double> _doctorDistances = {};

  // ✅ cache للصور من GetDoctorsBySearch — المفتاح هو doctor id
  final Map<String, String> _doctorImagesCache = {};

  @override
  void initState() {
    super.initState();
    _activateLocationAndFetch();
  }

  Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('token') ??
             prefs.getString('auth_token') ??
             prefs.getString('jwt') ??
             prefs.getString('tokenKey') ??
             prefs.getString('userToken');
    } catch (_) {
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════
  // ✅ جلب الصور من GetDoctorsBySearch وتخزينها في الـ cache
  // بيتعمل call واحد بس لكل التخصص، مش لكل دكتور
  // ══════════════════════════════════════════════════════════════
  Future<void> _fetchAndCacheDoctorImages() async {
    try {
      final token = await _getToken();
      if (token == null) return;

      final url = Uri.parse(
        'https://medix.runasp.net/api/Patient/GetDoctorsBySearch'
        '?searching.SpecilzationId=${widget.spec.id}',
      );

      final response = await http.get(url, headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        for (final item in data) {
          if (item is Map) {
            final id  = (item['id'] ?? item['doctorId'] ?? '').toString();
            final img = _extractImgUrl(item);
            if (id.isNotEmpty && img != null && img.isNotEmpty) {
              _doctorImagesCache[id] = img;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ _fetchAndCacheDoctorImages failed: $e');
    }
  }

  // ✅ استخرج الـ img URL من أي field ممكن في الـ response
  String? _extractImgUrl(dynamic item) {
    final candidates = [
      item['img'],
      item['image'],
      item['imageUrl'],
      item['profileImage'],
      item['profileImg'],
      item['photo'],
      item['photoUrl'],
      item['doctorImg'],
      item['doctorImage'],
      item['avatar'],
      item['picture'],
    ];
    for (final c in candidates) {
      final val = c?.toString().trim() ?? '';
      if (val.isNotEmpty) return val;
    }
    return null;
  }

  // ✅ جيب صورة الدكتور — أولاً من الـ response نفسه، وإلا من الـ cache
  String? _getDoctorImg(DoctorModel doctor) {
    // 1) لو الـ img موجود في الـ model نفسه وفيه قيمة → استخدمه
    final modelImg = doctor.img?.trim() ?? '';
    if (modelImg.isNotEmpty) return modelImg;

    // 2) جيبه من الـ cache اللي اتجمع من GetDoctorsBySearch
    return _doctorImagesCache[doctor.id];
  }

  DoctorModel _parseDoctor(dynamic item) {
    if (item is DoctorModel) return item;

    final String docId = (item['id'] ?? item['doctorId'] ?? '').toString();

    final num? distance = item['distance'];
    if (docId.isNotEmpty && distance != null) {
      _doctorDistances[docId] = double.tryParse(distance.toString()) ?? 0.0;
    }

    // ✅ استخرج الصورة من كل الأسماء الممكنة
    final String? imgUrl = _extractImgUrl(item);

    // ✅ لو الصورة موجودة في الـ response، احفظها في الـ cache فوراً
    if (docId.isNotEmpty && imgUrl != null && imgUrl.isNotEmpty) {
      _doctorImagesCache[docId] = imgUrl;
    }

    final mappedJson = {
      'id':             docId,
      'fullName':       item['fullName']       ?? item['doctorName'] ?? item['name'] ?? '',
      'specialization': item['specialization'] ?? '',
      'address':        item['address']        ?? item['addressInDetails'] ?? '',
      'city':           item['city']           ?? '',
      'governorate':    item['governorate']    ?? '',
      'price':          item['price']          ?? item['consultationFee'] ?? item['fee'] ?? 0,
      'consultationFee':item['price']          ?? item['consultationFee'] ?? item['fee'] ?? 0,
      'rattingAverage': double.tryParse(
          (item['rattingAverage'] ?? item['doctorRating'] ?? item['rating'] ?? 0.0).toString()) ?? 0.0,
      'experence':      item['experence']      ?? item['experience'] ?? '1',
      'degree':         item['degree']         ?? '',
      'img':            imgUrl,
      'clincNumbers':   item['clincNumbers']   ?? item['clinicNumbers'] ?? <String>[],
      'phone':          item['phone']          ?? '',
    };

    return DoctorModel.fromJson(mappedJson);
  }

  num _getDoctorPrice(DoctorModel doctor) {
    try {
      final dynamic doc = doctor;
      return doc.price ?? doc.consultationFee ?? 0;
    } catch (_) {
      return 0;
    }
  }

  double? _getDoctorDistance(DoctorModel doctor) => _doctorDistances[doctor.id];

  String _getDoctorAddress(DoctorModel doctor) {
    try {
      final dynamic doc = doctor;
      return doc.address ?? '';
    } catch (_) {
      return '';
    }
  }

  // ══════════════════════════════════════════════
  // GPS
  // ══════════════════════════════════════════════
  Future<void> _activateLocationAndFetch() async {
    setState(() { _loading = true; _error = null; });

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _error   = 'خدمات الموقع الجغرافي (GPS) غير مفعلة. يرجى تفعيلها من إعدادات الهاتف.';
        _loading = false;
      });
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _error   = 'تم رفض إذن الوصول للموقع الجغرافي.';
          _loading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _error   = 'إذن الوصول للموقع الجغرافي مرفوض دائماً. يرجى تفعيله من إعدادات التطبيق.';
        _loading = false;
      });
      return;
    }

    setState(() { _isLocationActive = true; });

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() { _currentPosition = position; });
      await _fetchNearestDoctors(position.latitude, position.longitude);
    } catch (e) {
      setState(() {
        _error   = 'خطأ أثناء الحصول على الموقع الجغرافي: $e';
        _loading = false;
      });
    }
  }

  // ══════════════════════════════════════════════
  // ✅ NEAREST DOCTORS — بعد الجلب بيعمل call واحد لـ GetDoctorsBySearch
  // عشان يجيب الصور ويحطها في الـ cache
  // ══════════════════════════════════════════════
  Future<void> _fetchNearestDoctors(double latitude, double longitude) async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = await _getToken();
      if (token == null) {
        setState(() {
          _error   = 'تعذر العثور على رمز تسجيل الدخول. يرجى إعادة تسجيل الدخول.';
          _loading = false;
        });
        return;
      }

      final url = Uri.parse(
        'https://medix.runasp.net/api/Patient/nearest-doctors?'
        'SpecializationId=${widget.spec.id}&'
        'Latitude=$latitude&'
        'Longitude=$longitude&'
        'Radius=${_radius.round()}',
      );

      final response = await http.get(url, headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode != 200) {
        if (mounted) setState(() {
          _error   = 'فشل جلب الأطباء القريبين. كود: ${response.statusCode}';
          _loading = false;
        });
        return;
      }

      final List<dynamic> data = json.decode(response.body);

      _doctorDistances.clear();
      final List<DoctorModel> parsed = [];
      for (var item in data) {
        try { parsed.add(_parseDoctor(item)); } catch (_) {}
      }

      // ✅ جيب الصور من GetDoctorsBySearch وحطها في الـ cache
      // بيشتغل في الخلفية — الـ UI بيظهر الدكاترة وبعدين الصور بتظهر
      await _fetchAndCacheDoctorImages();

      if (mounted) setState(() { _doctors = parsed; _loading = false; });
    } catch (e) {
      if (mounted) setState(() {
        _error   = 'خطأ في الاتصال بالسيرفر: $e';
        _loading = false;
      });
    }
  }

  // ══════════════════════════════════════════════
  // SEARCH API — للمحافظة والمركز
  // ══════════════════════════════════════════════
  Future<void> _fetchBySearch({
    String? governorateEn,
    String? city,
    int page = 1,
  }) async {
    setState(() { _loading = true; _error = null; _doctors = []; });
    try {
      final token = await _getToken();
      if (token == null) {
        setState(() {
          _error   = 'تعذر العثور على رمز تسجيل الدخول.';
          _loading = false;
        });
        return;
      }

      final params = <String, String>{
        'searching.SpecilzationId': widget.spec.id,
        'page': page.toString(),
      };
      if (governorateEn != null && governorateEn.isNotEmpty)
        params['searching.Governorate'] = governorateEn;
      if (city != null && city.isNotEmpty)
        params['searching.City'] = city;

      final url = Uri.parse('https://medix.runasp.net/api/Patient/GetDoctorsBySearch')
          .replace(queryParameters: params);

      final response = await http.get(url, headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _doctorDistances.clear();
        final List<DoctorModel> parsed = [];
        for (var item in data) {
          try { parsed.add(_parseDoctor(item)); } catch (_) {}
        }
        if (mounted) setState(() { _doctors = parsed; _loading = false; });
      } else {
        if (mounted) setState(() {
          _error   = 'فشل جلب الأطباء. كود: ${response.statusCode}';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() {
        _error   = 'خطأ في الاتصال بالسيرفر: $e';
        _loading = false;
      });
    }
  }

  void _onFilterChipSelected(String filter) {
    if (_selectedFilter == filter) return;
    setState(() { _selectedFilter = filter; });

    if (filter == 'الأقرب' && !_showGovernorateOnly && _currentPosition == null) {
      _activateLocationAndFetch();
    }
  }

  void _onGovernorateToggle(bool? val) {
    setState(() {
      _showGovernorateOnly = val ?? false;
      if (_showGovernorateOnly && _selectedGovernorateKey == null) {
        _selectedGovernorateKey = '1';
      }
    });
    if (_showGovernorateOnly) {
      _triggerSearchWithCurrentGovernorate();
    } else {
      if (_currentPosition != null) {
        _fetchNearestDoctors(_currentPosition!.latitude, _currentPosition!.longitude);
      } else {
        _activateLocationAndFetch();
      }
    }
  }

  void _triggerSearchWithCurrentGovernorate() {
    if (_selectedGovernorateKey == null) return;
    final govEn = GovernorateCities.englishNames[_selectedGovernorateKey];
    final city  = (_selectedCity?.isNotEmpty == true) ? _selectedCity : null;

    _fetchBySearch(governorateEn: govEn, city: city);
  }

  List<DoctorModel> get _sorted {
    List<DoctorModel> list = List<DoctorModel>.from(_doctors);

    switch (_selectedFilter) {
      case 'الأعلى تقييماً':
        list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
        break;
      case 'الأقل سعراً':
        list.sort((a, b) {
          final priceA = _getDoctorPrice(a);
          final priceB = _getDoctorPrice(b);
          return priceA.compareTo(priceB);
        });
        break;
      case 'الأقرب':
        final hasDistances = _doctorDistances.isNotEmpty;
        if (hasDistances) {
          list.sort((a, b) {
            final distA = _getDoctorDistance(a) ?? 999999;
            final distB = _getDoctorDistance(b) ?? 999999;
            return distA.compareTo(distB);
          });
        } else {
          list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
        }
        break;
      default:
        list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
    }
    return list;
  }

  // ══════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(children: [

        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFF0165FB),
            borderRadius: BorderRadius.only(
              bottomLeft:  Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon:      const Icon(Icons.arrow_forward_ios, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  'أطباء ${widget.displayName ?? widget.spec.name.replaceAll('_', ' ')}',
                  style: GoogleFonts.cairo(
                      fontSize: 20, fontWeight: FontWeight.bold,
                      color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),

        if (_loading)
          LinearProgressIndicator(color: widget.accentColor, minHeight: 3),

        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse:         true,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              _buildFilterChip('الأعلى تقييماً'),
              _buildFilterChip('الأقل سعراً'),
              _buildFilterChip('الأقرب'),
            ]),
          ),
        ),

        if (_selectedFilter == 'الأقرب' && !_isLocationActive && !_showGovernorateOnly)
          _buildActivateLocationBanner(),

        _buildFilterControlPanel(),

        if (!_loading && _doctors.isNotEmpty)
          Container(
            padding:   const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            alignment: Alignment.centerRight,
            child: Text(
              'النتائج (${_sorted.length} طبيب)',
              style: GoogleFonts.cairo(
                  fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
          ),

        Expanded(child: _buildListBody()),
      ]),
    ),
  );

  Widget _buildActivateLocationBanner() {
    return Container(
      margin:  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        const Color(0xFF0165FB).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: const Color(0xFF0165FB).withOpacity(0.2)),
      ),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.location_on, color: Color(0xFF0165FB), size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'لم يتم تفعيل تحديد الموقع الجغرافي بعد. اضغط هنا لعرض الأطباء الأقرب إليك.',
              style: GoogleFonts.cairo(
                  fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ElevatedButton.icon(
              onPressed: _activateLocationAndFetch,
              icon:  const Icon(Icons.gps_fixed, size: 16, color: Colors.white),
              label: Text('تفعيل الموقع الآن',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 12)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0165FB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _showGovernorateOnly     = true;
                  _selectedGovernorateKey  = '1';
                });
                _triggerSearchWithCurrentGovernorate();
              },
              child: Text(
                'تحديد يدوي للمحافظة',
                style: GoogleFonts.cairo(
                    fontSize: 12,
                    color:    const Color(0xFF0165FB),
                    decoration: TextDecoration.underline),
              ),
            ),
          ],
        ),
      ]),
    );
  }

  Widget _buildFilterControlPanel() {
    final List<String> cities = _selectedGovernorateKey != null
        ? (GovernorateCities.data[_selectedGovernorateKey] ?? [])
        : [];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color:   Colors.white,
      child: Column(children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Checkbox(
                value:       _showGovernorateOnly,
                activeColor: const Color(0xFF0165FB),
                onChanged: _onGovernorateToggle,
              ),
              Text(
                'فلترة بالمحافظة والمركز',
                style: GoogleFonts.cairo(
                    fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ]),

            if (_isLocationActive && !_showGovernorateOnly)
              Text(
                'نطاق: ${_radius.round()} كم',
                style: GoogleFonts.cairo(
                    fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.bold),
              ),
          ],
        ),

        if (_isLocationActive && !_showGovernorateOnly)
          Slider(
            value:      _radius.clamp(1.0, 50.0),
            min:        1.0,
            max:        50.0,
            divisions:  49,
            activeColor: const Color(0xFF0165FB),
            label:      '${_radius.round()} كم',
            onChanged: (val) => setState(() => _radius = val),
            onChangeEnd: (val) {
              if (_currentPosition != null) {
                _fetchNearestDoctors(
                    _currentPosition!.latitude, _currentPosition!.longitude);
              }
            },
          ),

        if (_showGovernorateOnly) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: _styledDropdown<String>(
                hint:  'المحافظة',
                value: _selectedGovernorateKey,
                items: GovernorateCities.displayNames.entries.map((e) =>
                    DropdownMenuItem(value: e.key, child: Text(e.value,
                        style: GoogleFonts.cairo(fontSize: 12)))).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedGovernorateKey = val;
                    _selectedCity = null;
                  });
                  if (val != null) _triggerSearchWithCurrentGovernorate();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _styledDropdown<String>(
                hint:  'المركز/المدينة',
                value: _selectedCity,
                items: cities.map((c) =>
                    DropdownMenuItem(value: c, child: Text(c,
                        style: GoogleFonts.cairo(fontSize: 12)))).toList(),
                onChanged: (val) {
                  setState(() { _selectedCity = val; });
                  _triggerSearchWithCurrentGovernorate();
                },
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _styledDropdown<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color:        Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value:      value,
          isExpanded: true,
          hint: Text(hint, style: GoogleFonts.cairo(fontSize: 12)),
          items:      items,
          onChanged:  onChanged,
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // LIST BODY
  // ══════════════════════════════════════════════
  Widget _buildListBody() {
    if (_loading && _doctors.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(color: widget.accentColor),
        const SizedBox(height: 16),
        Text('جاري البحث عن الدكاترة...',
            style: GoogleFonts.cairo(color: Colors.grey, fontSize: 14)),
      ]));
    }
    if (_error != null) return _ErrView(msg: _error!, onRetry: _activateLocationAndFetch);
    if (!_loading && _doctors.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.person_search, size: 80, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        Text('لا يوجد أطباء',
            style: GoogleFonts.cairo(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[600])),
        const SizedBox(height: 8),
        Text('لا يوجد دكاترة في هذا التخصص حالياً',
            style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[500])),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: _activateLocationAndFetch,
          icon:  const Icon(Icons.refresh),
          label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
        ),
      ]));
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (_showGovernorateOnly) {
          _triggerSearchWithCurrentGovernorate();
        } else if (_currentPosition != null) {
          await _fetchNearestDoctors(
              _currentPosition!.latitude, _currentPosition!.longitude);
        } else {
          await _activateLocationAndFetch();
        }
      },
      child: ListView.builder(
        padding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount:   _sorted.length,
        itemBuilder: (context, i) => _buildDoctorCard(_sorted[i]),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // DOCTOR CARD
  // ══════════════════════════════════════════════
  Widget _buildDoctorCard(DoctorModel doctor) {
    final String detailedAddress = _getDoctorAddress(doctor);
    final num    price           = _getDoctorPrice(doctor);
    final double? distance       = _getDoctorDistance(doctor);

    // ✅ جيب الصورة من الـ model أو من الـ cache
    final String? imgUrl = _getDoctorImg(doctor);

    return Card(
      margin:      const EdgeInsets.only(bottom: 16),
      elevation:   5,
      shadowColor: Colors.black.withOpacity(0.9),
      color:       Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── العمود الأيسر: التقييم، السعر، الحالة ──
              Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color:        Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      doctor.rattingAverage.toStringAsFixed(1),
                      style: GoogleFonts.cairo(
                          fontSize: 15, fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.star, size: 18, color: Colors.amber),
                  ]),
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color:  Colors.green.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
                  ),
                  child: Column(children: [
                    Text('سعر الكشف',
                        style: GoogleFonts.cairo(
                            fontSize: 11, color: Colors.grey[600])),
                    const SizedBox(height: 2),
                    Text(
                      price > 0 ? '$price ج.م' : 'غير محدد',
                      style: GoogleFonts.cairo(
                          fontSize: 11, fontWeight: FontWeight.bold,
                          color: Colors.green[700]),
                    ),
                  ]),
                ),
                const SizedBox(height: 6),

                Container(
                  width: 80,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color:        Colors.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Text('متاح',
                      style: GoogleFonts.cairo(
                          fontSize: 8, fontWeight: FontWeight.bold,
                          color: Colors.green[700]),
                      textAlign: TextAlign.center),
                ),
              ]),

              const SizedBox(width: 10),

              // ── العمود الأوسط: معلومات الدكتور ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('د. ${doctor.fullName.replaceAll('_', ' ')}',
                        style: GoogleFonts.cairo(
                            fontSize: 17, fontWeight: FontWeight.bold,
                            color: Colors.black87),
                        textAlign: TextAlign.right),
                    const SizedBox(height: 10),

                    if (doctor.degree?.isNotEmpty == true)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Flexible(
                          child: Text(doctor.degree!,
                              style: GoogleFonts.cairo(
                                  fontSize: 13, color: const Color(0xFF0165FB),
                                  fontWeight: FontWeight.w600),
                              textAlign: TextAlign.right),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.medical_services_rounded,
                            size: 16, color: Color(0xFF0165FB)),
                      ]),
                    const SizedBox(height: 10),

                    if (doctor.city.isNotEmpty || detailedAddress.isNotEmpty)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Flexible(
                          child: Text(
                            '${doctor.city}${detailedAddress.isNotEmpty ? " - $detailedAddress" : ""}',
                            style: GoogleFonts.cairo(
                                fontSize: 12, color: Colors.grey[600]),
                            textAlign: TextAlign.right,
                            maxLines:  2,
                            overflow:  TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.location_on_rounded,
                            size: 14, color: Colors.grey[600]),
                      ]),

                    if (distance != null) ...[
                      const SizedBox(height: 6),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text(
                          'يبعد ${distance.toStringAsFixed(1)} كم',
                          style: GoogleFonts.cairo(
                              fontSize: 12,
                              color:    Colors.blue[700],
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.alt_route, size: 14, color: Colors.blue[700]),
                      ]),
                    ],

                    const SizedBox(height: 6),
                    if (doctor.experence?.isNotEmpty == true)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('${doctor.experence} سنة خبرة',
                            style: GoogleFonts.cairo(
                                fontSize: 12, color: Colors.grey[600])),
                        const SizedBox(width: 4),
                        Icon(Icons.work_history_rounded,
                            size: 14, color: Colors.grey[600]),
                      ]),

                    if (doctor.clincNumbers.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Flexible(
                          child: Text(doctor.clincNumbers.first,
                              style: GoogleFonts.cairo(
                                  fontSize: 12, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.phone_rounded,
                            size: 14, color: Colors.grey[600]),
                      ]),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 16),

              // ✅ صورة الدكتور — من الـ cache أو من الـ model
              Column(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    width:  80,
                    height: 110,
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: const Color(0xFF0165FB).withOpacity(0.2),
                          width: 2),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: imgUrl != null && imgUrl.isNotEmpty
                        ? Image.network(
                            imgUrl,
                            width:  80,
                            height: 110,
                            fit:    BoxFit.cover,
                            frameBuilder: (ctx, child, frame, wasSynchronouslyLoaded) {
                              if (wasSynchronouslyLoaded) return child;
                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: frame != null
                                    ? child
                                    : Container(
                                        width:  80,
                                        height: 110,
                                        color:  Colors.grey[100],
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFF0165FB)),
                                        ),
                                      ),
                              );
                            },
                            errorBuilder: (ctx, err, stack) => Container(
                              width:  80,
                              height: 110,
                              color:  Colors.grey[100],
                              child: Icon(Icons.person_rounded,
                                  size: 45, color: Colors.grey[400]),
                            ),
                          )
                        : Container(
                            width:  80,
                            height: 110,
                            color:  Colors.grey[100],
                            child: Icon(Icons.person_rounded,
                                size: 45, color: Colors.grey[400]),
                          ),
                  ),
                ),
              ]),
            ],
          ),

          const SizedBox(height: 6),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                Colors.grey[300]!,
                Colors.transparent,
              ]),
            ),
          ),
          const SizedBox(height: 9),

          // ── أزرار الحجز والبروفايل ──
          Row(children: [
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => BookingPage(doctor: doctor),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0165FB),
                  foregroundColor: Colors.white,
                  padding:         const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation:   0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('حجز موعد',
                        style: GoogleFonts.cairo(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    const Icon(Icons.calendar_month_rounded, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 1,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DoctorProfilePage(doctorId: doctor.id),
                  ));
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0165FB),
                  side: const BorderSide(color: Color(0xFF0165FB), width: 1.6),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 19),
                    Text('الملف\nالشخصي',
                        style: GoogleFonts.cairo(
                            fontSize: 11, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: FilterChip(
        label: Text(label,
            style: GoogleFonts.cairo(
                fontSize:   14,
                fontWeight: FontWeight.w600,
                color:      isSelected ? Colors.white : Colors.black87)),
        selected:        isSelected,
        onSelected:      (v) { if (v) _onFilterChipSelected(label); },
        backgroundColor: Colors.grey[200],
        selectedColor:   const Color(0xFF0165FB),
        checkmarkColor:  Colors.white,
        side:            BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ══════════════════════════════════════════════════════════════════
class _SpecCard extends StatelessWidget {
  final SpecializationModel spec;
  final String       displayName;
  final String       imagePath;
  final String       description;
  final Color        accentColor;
  final VoidCallback onTap;

  const _SpecCard({
    required this.spec,
    required this.displayName,
    required this.imagePath,
    required this.description,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin:    const EdgeInsets.only(bottom: 12),
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: InkWell(
      onTap:        onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CircleAvatar(
            radius:          30,
            backgroundImage: AssetImage(imagePath),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(displayName,
                    style: GoogleFonts.cairo(
                        fontSize: 18, fontWeight: FontWeight.bold,
                        color: Colors.black87),
                    textAlign: TextAlign.right),
                const SizedBox(height: 4),
                Text(description,
                    style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: const Color.fromARGB(255, 71, 61, 212)),
                    textAlign: TextAlign.right,
                    maxLines:  2,
                    overflow:  TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios,
              size: 16, color: Color.fromARGB(255, 8, 8, 211)),
        ]),
      ),
    ),
  );
}

class _ErrView extends StatelessWidget {
  final String       msg;
  final VoidCallback onRetry;
  const _ErrView({required this.msg, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
        const SizedBox(height: 12),
        Text(msg,
            style:     GoogleFonts.cairo(fontSize: 14, color: Colors.grey.shade700),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: onRetry,
          icon:  const Icon(Icons.refresh, color: Colors.white),
          label: Text('إعادة المحاولة',
              style: GoogleFonts.cairo(color: Colors.white)),
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0165FB),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10))),
        ),
      ]),
    ),
  );
}