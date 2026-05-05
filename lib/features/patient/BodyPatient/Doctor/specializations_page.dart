// lib/features/patient/BodyPatient/Doctor/specializations_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/booking_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/doctor_profile_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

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

  // ✅ خريطة ترجمة الأسماء من الإنجليزية للعربية
  static const Map<String, String> _translationMap = {};

  /// ✅ تنظيف الاسم: إزالة _ واستبدالها بمسافة، ثم ترجمة للعربي إن وُجد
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
                  // ✅ استخدام الاسم المنظف في كل مكان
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
  final String?             displayName; // ✅ الاسم المنظف والمترجم (اختياري)
  final Color               accentColor;
  const DoctorsListPage({
    super.key,
    required this.spec,
    this.displayName,          // ← اختياري عشان الأماكن التانية لا تتكسر
    required this.accentColor,
  });
  @override
  State<DoctorsListPage> createState() => _DoctorsListPageState();
}

class _DoctorsListPageState extends State<DoctorsListPage> {
  List<DoctorModel> _doctors = [];
  bool    _loading = true;
  String? _error;
  String  _selectedFilter = 'الكل';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; _doctors = []; });
    try {
      final logged = await MedixApiService.isLoggedIn();
      if (!logged) {
        if (mounted) setState(() {
          _error   = 'يجب تسجيل الدخول أولاً لعرض الدكاترة';
          _loading = false;
        });
        return;
      }
      await MedixApiService.getAllDoctorsBySpecialization(
        widget.spec.id,
        onProgress: (partial) {
          if (mounted) setState(() { _doctors = partial; _loading = false; });
        },
      );
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() {
        _error   = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<DoctorModel> get _sorted {
    final list = List<DoctorModel>.from(_doctors);
    switch (_selectedFilter) {
      case 'الأعلى تقييماً':
        list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
        break;
      case 'الأقل سعراً':
        // ✅ TODO: list.sort((a, b) => a.consultationFee.compareTo(b.consultationFee));
        break;
      case 'الأقرب':
        list.sort((a, b) => a.city.compareTo(b.city));
        break;
      default:
        list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
    }
    return list;
  }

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
                  // ✅ استخدام displayName المترجم، أو تنظيف spec.name كـ fallback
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
              _buildFilterChip('الكل'),
            ]),
          ),
        ),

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

  Widget _buildListBody() {
    if (_loading && _doctors.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(color: widget.accentColor),
        const SizedBox(height: 16),
        Text('جاري البحث عن الدكاترة...',
            style: GoogleFonts.cairo(color: Colors.grey, fontSize: 14)),
      ]));
    }
    if (_error != null) return _ErrView(msg: _error!, onRetry: _load);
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
          onPressed: _load,
          icon:  const Icon(Icons.refresh),
          label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
        ),
      ]));
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount:   _sorted.length,
        itemBuilder: (context, i) => _buildDoctorCard(_sorted[i]),
      ),
    );
  }

  Widget _buildDoctorCard(DoctorModel doctor) {
    final bool isAvailable = true;

    return Card(
      margin:      const EdgeInsets.only(bottom: 16),
      elevation:   5,
      shadowColor: Colors.black.withOpacity(0.9),
      color:       Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap:        () {},
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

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
                      color: const Color.fromARGB(255, 4, 255, 238).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
                    ),
                    child: Column(children: [
                      Text('سعر الكشف',
                          style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600])),
                      const SizedBox(height: 2),
                      Text('قريباً',
                          style: GoogleFonts.cairo(
                              fontSize: 11, fontWeight: FontWeight.bold,
                              color: Colors.green[700])),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 80,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? Colors.green.withOpacity(0.15)
                          : Colors.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isAvailable
                            ? Colors.green.withOpacity(0.3)
                            : Colors.red.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isAvailable ? 'متاح' : 'مشغول',
                      style: GoogleFonts.cairo(
                          fontSize: 8, fontWeight: FontWeight.bold,
                          color: isAvailable ? Colors.green[700] : Colors.red[700]),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ]),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('د. ${doctor.fullName}',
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
                      if (doctor.city.isNotEmpty)
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          Flexible(
                            child: Text(doctor.city,
                                style: GoogleFonts.cairo(
                                    fontSize: 12, color: Colors.grey[600]),
                                textAlign: TextAlign.right),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.location_on_rounded,
                              size: 14, color: Colors.grey[600]),
                        ]),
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

                Column(children: [
                  Container(
                    width:  80,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: LinearGradient(
                        begin:  Alignment.topLeft,
                        end:    Alignment.bottomRight,
                        colors: [
                          const Color(0xFF0165FB).withOpacity(0.1),
                          Colors.grey[200]!,
                        ],
                      ),
                      border: Border.all(
                          color: const Color(0xFF0165FB).withOpacity(0.2), width: 2),
                      boxShadow: [BoxShadow(
                          color:      Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset:     const Offset(0, 2))],
                      image: doctor.img?.isNotEmpty == true
                          ? DecorationImage(
                              image: NetworkImage(doctor.img!),
                              fit:   BoxFit.cover,
                            )
                          : null,
                    ),
                    child: doctor.img?.isNotEmpty != true
                        ? Icon(Icons.person_rounded, size: 45, color: Colors.grey[400])
                        : null,
                  ),
                  const SizedBox(height: 8),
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

            Row(children: [
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
              Navigator.push(context, MaterialPageRoute(
              builder: (_) => BookingPage(doctor: doctor),
));                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0165FB),
                    foregroundColor: Colors.white,
                    padding:         const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation:   0,
                    shadowColor: const Color(0xFF0165FB).withOpacity(0.3),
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

                    Navigator.push(
                           context,
                           MaterialPageRoute(
                           builder: (context) => DoctorProfilePage(
                           doctorId: doctor.id,
                                                    ),
                                                   ),
                                                  );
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
                      const SizedBox(height: 0),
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
        onSelected:      (v) { if (v) setState(() => _selectedFilter = label); },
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
  final String       displayName; // ✅ الاسم المنظف والمترجم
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
                // ✅ عرض displayName المترجم بدل spec.name الخام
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
          label: Text('إعادة المحاولة', style: GoogleFonts.cairo(color: Colors.white)),
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0165FB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        ),
      ]),
    ),
  );
}