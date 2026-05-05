// lib/features/patient/BodyPatient/Nurse/screens/patient_search_nurse_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

// ── أنواع الفلتر ──────────────────────────────────────
enum _FilterType { all, nearest, governorate, cheapest, topRated }

class PatientSearchNurseScreen extends StatefulWidget {
  const PatientSearchNurseScreen({super.key});

  @override
  State<PatientSearchNurseScreen> createState() =>
      _PatientSearchNurseScreenState();
}

class _PatientSearchNurseScreenState extends State<PatientSearchNurseScreen>
    with AutomaticKeepAliveClientMixin {
  final _nameController = TextEditingController();

  List<dynamic> _allNurses      = [];  // النتائج الخام من الـ API
  List<dynamic> _displayNurses  = [];  // النتائج بعد تطبيق الفلتر
  bool _isLoading               = false;
  String? _error;

  _FilterType _activeFilter         = _FilterType.all;
  String?     _selectedGovernorate;   // يُستخدم فقط مع فلتر governorate

  // ── ثابت: المحافظة القريبة ────────────────────────────
  static const String _nearestGovernorate = 'KafrElSheikh';

  // ── خريطة المحافظات (عربي → إنجليزي للـ API) ─────────
  static const Map<String, String> _governorateApiMap = {
    'القاهرة':       'Cairo',
    'الإسكندرية':    'Alexandria',
    'الجيزة':        'Giza',
    'الإسماعيلية':   'Ismailia',
    'بورسعيد':       'PortSaid',
    'السويس':        'Suez',
    'الدقهلية':      'Dakahlia',
    'الشرقية':       'Sharqia',
    'القليوبية':     'Qalyubia',
    'كفر الشيخ':     'KafrElSheikh',
    'الغربية':       'Gharbia',
    'المنوفية':      'Monufia',
    'البحيرة':       'Beheira',
    'دمياط':         'Damietta',
    'الفيوم':        'Faiyum',
    'بني سويف':      'BeniSuef',
    'المنيا':        'Minya',
    'أسيوط':         'Assiut',
    'سوهاج':         'Sohag',
    'قنا':           'Qena',
    'الأقصر':        'Luxor',
    'أسوان':         'Aswan',
    'البحر الأحمر':  'RedSea',
    'الوادي الجديد': 'NewValley',
    'مطروح':         'Matruh',
    'شمال سيناء':    'NorthSinai',
    'جنوب سيناء':    'SouthSinai',
  };

  // ── خريطة المحافظة → مدنها ────────────────────────────
  static const Map<String, List<String>> _governorateCities = {
    'القاهرة':       ['مدينة نصر', 'هليوبوليس', 'المعادي', 'مصر الجديدة', 'شبرا', 'عين شمس', 'حلوان', 'المطرية', 'التجمع الخامس', 'أكتوبر'],
    'الإسكندرية':    ['المنتزه', 'العجمي', 'سيدي بشر', 'كليوباترا', 'العطارين', 'الرمل', 'الدخيلة'],
    'الجيزة':        ['الدقي', 'العجوزة', 'المهندسين', 'إمبابة', 'بولاق الدكرور', '6 أكتوبر', 'الشيخ زايد'],
    'الإسماعيلية':   ['الإسماعيلية', 'فايد', 'القنطرة', 'أبو صوير'],
    'بورسعيد':       ['بورسعيد', 'بور فؤاد', 'الزهور', 'المناخ'],
    'السويس':        ['السويس', 'عتاقة', 'الأربعين', 'فيصل'],
    'الدقهلية':      ['المنصورة', 'طلخا', 'ميت غمر', 'بلقاس', 'منية النصر'],
    'الشرقية':       ['الزقازيق', 'العاشر من رمضان', 'بلبيس', 'منيا القمح', 'أبو حماد'],
    'القليوبية':     ['بنها', 'قليوب', 'شبرا الخيمة', 'الخانكة', 'القناطر'],
    'كفر الشيخ':     ['كفر الشيخ', 'دسوق', 'فوه', 'بيلا', 'مطوبس', 'بلطيم', 'سيدي سالم'],
    'الغربية':       ['طنطا', 'المحلة الكبرى', 'كفر الزيات', 'زفتى', 'السنطة'],
    'المنوفية':      ['شبين الكوم', 'منوف', 'أشمون', 'السادات', 'الباجور'],
    'البحيرة':       ['دمنهور', 'كفر الدوار', 'أبو حمص', 'رشيد', 'الدلنجات'],
    'دمياط':         ['دمياط', 'رأس البر', 'فارسكور', 'الزرقا', 'كفر سعد'],
    'الفيوم':        ['الفيوم', 'سنورس', 'إطسا', 'طامية', 'يوسف الصديق'],
    'بني سويف':      ['بني سويف', 'الواسطى', 'ناصر', 'إهناسيا', 'ببا'],
    'المنيا':        ['المنيا', 'ملوي', 'سمالوط', 'مغاغة', 'أبو قرقاص'],
    'أسيوط':         ['أسيوط', 'ديروط', 'منفلوط', 'أبو تيج', 'الغنايم'],
    'سوهاج':         ['سوهاج', 'طهطا', 'جرجا', 'أخميم', 'المراغة'],
    'قنا':           ['قنا', 'نجع حمادي', 'دشنا', 'أبو تشت', 'قوص'],
    'الأقصر':        ['الأقصر', 'إسنا', 'أرمنت', 'الطود'],
    'أسوان':         ['أسوان', 'كوم أمبو', 'إدفو', 'نصر النوبة'],
    'البحر الأحمر':  ['الغردقة', 'سفاجا', 'القصير', 'مرسى علم', 'رأس غارب'],
    'الوادي الجديد': ['الخارجة', 'الداخلة', 'الفرافرة', 'بلاط'],
    'مطروح':         ['مرسى مطروح', 'سيوة', 'الضبعة', 'السلوم'],
    'شمال سيناء':    ['العريش', 'الشيخ زويد', 'رفح', 'بئر العبد'],
    'جنوب سيناء':    ['شرم الشيخ', 'دهب', 'طابا', 'أبو رديس', 'نويبع'],
  };

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // ── تحميل كل الممرضين عند فتح الصفحة ──
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ── تحميل الكل (بدون فلتر) ───────────────────────────
  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error     = null;
    });
    try {
      final results = await BookingApiService.searchNurses(
           minPrice: 0,   // Searching.Name فاضي
      );
      if (!mounted) return;
      setState(() {
        _allNurses     = results;
        _displayNurses = results;
        _isLoading     = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error     = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ── بحث بالاسم ───────────────────────────────────────
  Future<void> _searchByName() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();

    setState(() {
      _isLoading      = true;
      _error          = null;
      _activeFilter   = _FilterType.all;
      _selectedGovernorate = null;
    });

    try {
      final results = await BookingApiService.searchNurses(
        name: name.isEmpty ? '' : name,
      );
      if (!mounted) return;
      setState(() {
        _allNurses     = results;
        _displayNurses = results;
        _isLoading     = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _error     = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ── تطبيق الفلتر المختار ─────────────────────────────
  void _applyFilter(_FilterType filter, {String? governorate}) {
    setState(() {
      _activeFilter = filter;
      if (governorate != null) _selectedGovernorate = governorate;

      switch (filter) {
        case _FilterType.all:
          _displayNurses = List.from(_allNurses);

        case _FilterType.nearest:
          // كفر الشيخ hard-coded
          _displayNurses = _allNurses.where((n) {
            final gov = (n['governorate'] as String? ?? '').toLowerCase();
            return gov == _nearestGovernorate.toLowerCase() ||
                   gov == 'kafrelsheikhGovernorate'.toLowerCase() ||
                   gov.contains('kafr') ||
                   gov.contains('كفر');
          }).toList();

        case _FilterType.governorate:
          if (_selectedGovernorate != null) {
            final apiVal = _governorateApiMap[_selectedGovernorate]?.toLowerCase() ?? '';
            _displayNurses = _allNurses.where((n) {
              final gov = (n['governorate'] as String? ?? '').toLowerCase();
              return gov == apiVal || gov.contains(apiVal);
            }).toList();
          }

        case _FilterType.cheapest:
          _displayNurses = List.from(_allNurses)
            ..sort((a, b) {
              final pa = (a['pricePerDay'] as num?)?.toDouble() ?? double.infinity;
              final pb = (b['pricePerDay'] as num?)?.toDouble() ?? double.infinity;
              return pa.compareTo(pb);
            });

        case _FilterType.topRated:
          // TODO: استبدل بـ API endpoint للتقييم لما يكون جاهز
          _displayNurses = List.from(_allNurses)
            ..sort((a, b) {
              final ra = (a['rattingAverage'] as num?)?.toDouble() ?? 0.0;
              final rb = (b['rattingAverage'] as num?)?.toDouble() ?? 0.0;
              return rb.compareTo(ra);  // تنازلي
            });
      }
    });
  }

  // ── اختيار المحافظة من dialog ─────────────────────────
  Future<void> _showGovernorateDialog() async {
    String? pickedGov    = _selectedGovernorate;
    String? pickedCity;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text('اختر المحافظة والمدينة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Dropdown المحافظة ──
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: pickedGov,
                      isExpanded: true,
                      hint: Text('اختر المحافظة',
                          style: GoogleFonts.cairo(
                              color: AppColors.textGrey,
                              fontSize: 13)),
                      style: GoogleFonts.cairo(
                          color: AppColors.textDark, fontSize: 13),
                      items: _governorateApiMap.keys
                          .map((g) => DropdownMenuItem(
                                value: g,
                                child: Text(g,
                                    style:
                                        GoogleFonts.cairo(fontSize: 13)),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setLocal(() {
                            pickedGov  = v;
                            pickedCity = null;
                          }),
                    ),
                  ),
                ),

                // ── Dropdown المدينة (يظهر بعد اختيار المحافظة) ──
                if (pickedGov != null &&
                    (_governorateCities[pickedGov]?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: pickedCity,
                        isExpanded: true,
                        hint: Text('اختر المدينة (اختياري)',
                            style: GoogleFonts.cairo(
                                color: AppColors.textGrey,
                                fontSize: 13)),
                        style: GoogleFonts.cairo(
                            color: AppColors.textDark, fontSize: 13),
                        items: [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Text('كل المدن',
                                style:
                                    GoogleFonts.cairo(fontSize: 13)),
                          ),
                          ...(_governorateCities[pickedGov] ?? [])
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c,
                                        style: GoogleFonts.cairo(
                                            fontSize: 13)),
                                  )),
                        ],
                        onChanged: (v) =>
                            setLocal(() => pickedCity = v),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء',
                  style:
                      GoogleFonts.cairo(color: AppColors.textGrey)),
            ),
            ElevatedButton(
              onPressed: pickedGov == null
                  ? null
                  : () {
                      Navigator.pop(ctx);
                      _selectedGovernorate = pickedGov;
                      // فلتر مدمج: محافظة + مدينة اختياري
                      setState(() {
                        _activeFilter = _FilterType.governorate;
                        final apiGov = _governorateApiMap[pickedGov]?.toLowerCase() ?? '';
                        _displayNurses = _allNurses.where((n) {
                          final gov = (n['governorate'] as String? ?? '').toLowerCase();
                          final city = (n['city'] as String? ?? '').toLowerCase();
                          final govMatch = gov == apiGov || gov.contains(apiGov);
                          if (pickedCity != null && pickedCity!.isNotEmpty) {
                            return govMatch &&
                                city.contains(pickedCity!.toLowerCase());
                          }
                          return govMatch;
                        }).toList();
                      });
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('تطبيق',
                  style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── حجز ──────────────────────────────────────────────
  Future<void> _bookNurse(String nurseId, String nurseName) async {
    final confirmed = await _showConfirmDialog(nurseName);
    if (!confirmed) return;
    try {
      final ok = await BookingApiService.bookNurse(nurseId);
      if (!mounted) return;
      _snack(
        ok
            ? '✓ تم إرسال طلب الحجز لـ $nurseName'
            : 'فشل إرسال الطلب، حاول مرة أخرى',
        ok ? AppColors.success : AppColors.error,
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      _snack('حدث خطأ: ${msg.replaceAll('Exception: ', '')}',
          AppColors.error);
    }
  }

  Future<bool> _showConfirmDialog(String nurseName) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text('تأكيد الحجز',
                style:
                    GoogleFonts.cairo(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(nurseName,
                            style: GoogleFonts.cairo(
                                fontSize: 14,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('هل تريد إرسال طلب الحجز لهذا الممرض/ة؟',
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: AppColors.textGrey),
                    textAlign: TextAlign.center),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(
                        color: AppColors.textGrey)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('تأكيد',
                    style:
                        GoogleFonts.cairo(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'ابحث عن ممرض/ة',
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
              fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          _buildSearchPanel(),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  // ── لوحة البحث والفلاتر ──────────────────────────────
  Widget _buildSearchPanel() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        children: [
          // ── Search Bar ──
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: GoogleFonts.cairo(fontSize: 13),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchByName(),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الممرض/ة...',
                    hintStyle: GoogleFonts.cairo(
                        color: AppColors.textGrey, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.primary, size: 20),
                    suffixIcon: ValueListenableBuilder(
                      valueListenable: _nameController,
                      builder: (_, val, __) => val.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded,
                                  size: 18, color: AppColors.textGrey),
                              onPressed: () {
                                _nameController.clear();
                                _loadAll();
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                    filled: true,
                    fillColor: AppColors.bg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _isLoading ? null : _searchByName,
                child: Container(
                  height: 46,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    gradient: _isLoading
                        ? null
                        : const LinearGradient(colors: [
                            AppColors.primary,
                            AppColors.accent
                          ]),
                    color: _isLoading ? AppColors.divider : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text('بحث',
                            style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Filter Chips ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'الكل',
                  icon: Icons.grid_view_rounded,
                  active: _activeFilter == _FilterType.all,
                  onTap: () => _applyFilter(_FilterType.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'الأقرب',
                  icon: Icons.near_me_rounded,
                  active: _activeFilter == _FilterType.nearest,
                  onTap: () => _applyFilter(_FilterType.nearest),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: _selectedGovernorate != null &&
                          _activeFilter == _FilterType.governorate
                      ? _selectedGovernorate!
                      : 'المحافظة',
                  icon: Icons.map_rounded,
                  active: _activeFilter == _FilterType.governorate,
                  trailing: Icons.keyboard_arrow_down_rounded,
                  onTap: _showGovernorateDialog,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'الأقل سعرًا',
                  icon: Icons.payments_rounded,
                  active: _activeFilter == _FilterType.cheapest,
                  onTap: () => _applyFilter(_FilterType.cheapest),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'الأعلى تقييمًا',
                  icon: Icons.star_rounded,
                  active: _activeFilter == _FilterType.topRated,
                  onTap: () => _applyFilter(_FilterType.topRated),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── النتائج ───────────────────────────────────────────
  Widget _buildResults() {
    if (_isLoading) return const LoadingWidget();

    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _loadAll);
    }

    if (_displayNurses.isEmpty) {
      return EmptyState(
        message: 'لا توجد نتائج\nجرب تغيير معايير البحث',
        icon: Icons.person_search_rounded,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Text(
                '${_displayNurses.length} نتيجة',
                style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textGrey,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: _displayNurses.length,
            itemBuilder: (ctx, i) {
              final nurse = _displayNurses[i] as Map<String, dynamic>;
              return _NurseCard(
                nurse: nurse,
                onBook: () => _bookNurse(
                  nurse['id']?.toString() ?? '',
                  nurse['fullName']?.toString() ?? 'الممرض/ة',
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════
// FILTER CHIP WIDGET
// ════════════════════════════════════════════════════════

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final IconData? trailing;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.divider,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color:
                    active ? AppColors.primary : AppColors.textGrey),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight:
                    active ? FontWeight.w700 : FontWeight.w500,
                color:
                    active ? AppColors.primary : AppColors.textGrey,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 2),
              Icon(trailing,
                  size: 14,
                  color: active
                      ? AppColors.primary
                      : AppColors.textGrey),
            ],
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// NURSE CARD WIDGET
// ════════════════════════════════════════════════════════

class _NurseCard extends StatelessWidget {
  final Map<String, dynamic> nurse;
  final VoidCallback onBook;

  const _NurseCard({required this.nurse, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final fullName    = nurse['fullName']?.toString()                 ?? 'ممرض/ة';
    final gender      = nurse['gender']?.toString()                   ?? '';
    final city        = nurse['city']?.toString()                     ?? '';
    final governorate = nurse['governorate']?.toString()              ?? '';
    final rating      = (nurse['rattingAverage'] as num?)?.toDouble() ?? 0.0;
    final price       = (nurse['pricePerDay']    as num?)?.toDouble() ?? 0.0;
    final degree      = nurse['degree']?.toString()                   ?? '';
    final experience  = nurse['experence']?.toString()                ?? '';
    final imgUrl      = nurse['img']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor:
                      AppColors.primary.withOpacity(0.1),
                  backgroundImage: imgUrl != null && imgUrl.isNotEmpty
                      ? NetworkImage(imgUrl)
                      : null,
                  child: (imgUrl == null || imgUrl.isEmpty)
                      ? Icon(
                          gender.toLowerCase() == 'female'
                              ? Icons.woman_rounded
                              : Icons.man_rounded,
                          color: AppColors.primary,
                          size: 28,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fullName,
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textDark)),
                      if (degree.isNotEmpty)
                        Text(degree,
                            style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: AppColors.textGrey)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.warning, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        rating.toStringAsFixed(1),
                        style: GoogleFonts.cairo(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 12),

            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if (city.isNotEmpty || governorate.isNotEmpty)
                  _InfoChip(
                    icon: Icons.location_on_rounded,
                    label:
                        '${city.isNotEmpty ? city : ''}${city.isNotEmpty && governorate.isNotEmpty ? '، ' : ''}${governorate.isNotEmpty ? governorate : ''}',
                    color: AppColors.primary,
                  ),
                if (experience.isNotEmpty)
                  _InfoChip(
                    icon: Icons.work_rounded,
                    label: '$experience خبرة',
                    color: AppColors.accent,
                  ),
                if (price > 0)
                  _InfoChip(
                    icon: Icons.payments_rounded,
                    label: '${price.toStringAsFixed(0)} جنيه/يوم',
                    color: AppColors.success,
                  ),
              ],
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: onBook,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text('احجز الآن',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Info Chip ─────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}