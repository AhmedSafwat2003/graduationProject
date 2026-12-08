// lib/features/patient/BodyPatient/Nurse/screens/patient_search_nurse_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/patient/patient_nurse_constants.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/patient/patient_nurse_hub_screen.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/services/booking_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/widgets/shared_widgets.dart';

class PatientSearchNurseScreen extends StatefulWidget {
  const PatientSearchNurseScreen({super.key});

  @override
  State<PatientSearchNurseScreen> createState() =>
      _PatientSearchNurseScreenState();
}

class _PatientSearchNurseScreenState extends State<PatientSearchNurseScreen>
    with AutomaticKeepAliveClientMixin {
  final _nameController = TextEditingController();

  List<dynamic> _nurses = [];
  bool _isLoading = false;
  bool _initialLoading = true;
  String? _error;

  // ── فلاتر المحافظة/المدينة ─────────────────────────────
  // القيمة اللي بتتبعت للـ API (إنجليزي، زي KafrElSheikh / Beheira ...)
  String? _governorateApi;
  // القيمة اللي بتتعرض للمستخدم (عربي) — مشتقة من governorateMap
  String? _governorateAr;
  String? _selectedCity;

  // ── فلتر السعر (رينج) ──────────────────────────────────
  double? _minPrice;
  double? _maxPrice;

  // ── فلتر التقييم ───────────────────────────────────────
  int _minStars = 0;

  // ── محافظة المريض الأصلية (عشان زرار "إعادة الضبط") ─────
  String? _myGovernorateApi;
  String? _myGovernorateAr;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ── إيجاد الاسم العربي المقابل لقيمة إنجليزية في governorateMap ──
  String? _arabicNameOf(String? apiValue) {
    if (apiValue == null || apiValue.isEmpty) return null;
    for (final entry in PatientNurseConstants.governorateMap.entries) {
      if (entry.value == apiValue) return entry.key;
    }
    return null;
  }

  // ── تحميل أولي: هات محافظة المريض من بروفايله، وابحث بيها كافتراضي ──
  Future<void> _initLoad() async {
    try {
      final profile = await BookingApiService.getPatientProfile();
      final gov = profile?['governorate']?.toString();
      if (gov != null && gov.isNotEmpty) {
        _myGovernorateApi = gov;
        _myGovernorateAr = _arabicNameOf(gov);
        _governorateApi = gov;
        _governorateAr = _myGovernorateAr;
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('UNAUTHORIZED') || msg.contains('NO_TOKEN')) {
        await BookingApiService.clearSession();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      // لو فشل جلب البروفايل لأي سبب، هيبحث في كل المحافظات عادي
    }
    if (!mounted) return;
    setState(() => _initialLoading = false);
    _runSearch();
  }

  // ── نداء موحّد للـ API بكل الفلاتر الحالية مع بعض ──────
  Future<void> _runSearch() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await BookingApiService.searchNurses(
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        governorate: _governorateApi,
        city: _selectedCity,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        rate: _minStars > 0
            ? PatientNurseConstants.ratingWordFromStars(_minStars)
            : null,
      );

      if (!mounted) return;
      setState(() {
        _nurses = results;
        _isLoading = false;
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
        _error = msg.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ── إعادة الضبط: رجوع لمحافظة المريض ومسح باقي الفلاتر ──
  void _resetFilters() {
    setState(() {
      _governorateApi = _myGovernorateApi;
      _governorateAr = _myGovernorateAr;
      _selectedCity = null;
      _minPrice = null;
      _maxPrice = null;
      _minStars = 0;
      _nameController.clear();
    });
    _runSearch();
  }

  // ── اختيار المحافظة/المدينة ────────────────────────────
  Future<void> _showGovernorateDialog() async {
    String? pickedGov = _governorateAr;
    String? pickedCity = _selectedCity;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('اختر المحافظة والمدينة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: pickedGov,
                      isExpanded: true,
                      hint: Text('كل المحافظات',
                          style: GoogleFonts.cairo(
                              color: AppColors.textGrey, fontSize: 13)),
                      style:
                          GoogleFonts.cairo(color: AppColors.textDark, fontSize: 13),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('كل المحافظات',
                              style: GoogleFonts.cairo(fontSize: 13)),
                        ),
                        ...PatientNurseConstants.governorateMap.keys.map(
                          (g) => DropdownMenuItem<String?>(
                            value: g,
                            child: Text(g, style: GoogleFonts.cairo(fontSize: 13)),
                          ),
                        ),
                      ],
                      onChanged: (v) => setLocal(() {
                        pickedGov = v;
                        pickedCity = null;
                      }),
                    ),
                  ),
                ),
                if (pickedGov != null &&
                    (PatientNurseConstants.governorateCities[pickedGov]
                            ?.isNotEmpty ??
                        false)) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: pickedCity,
                        isExpanded: true,
                        hint: Text('اختر المدينة (اختياري)',
                            style: GoogleFonts.cairo(
                                color: AppColors.textGrey, fontSize: 13)),
                        style: GoogleFonts.cairo(
                            color: AppColors.textDark, fontSize: 13),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('كل المدن',
                                style: GoogleFonts.cairo(fontSize: 13)),
                          ),
                          ...(PatientNurseConstants.governorateCities[pickedGov] ??
                                  [])
                              .map((c) => DropdownMenuItem<String?>(
                                    value: c,
                                    child:
                                        Text(c, style: GoogleFonts.cairo(fontSize: 13)),
                                  )),
                        ],
                        onChanged: (v) => setLocal(() => pickedCity = v),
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
              child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.textGrey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _governorateAr = pickedGov;
                  _governorateApi = pickedGov == null
                      ? null
                      : PatientNurseConstants.governorateMap[pickedGov!];
                  _selectedCity = pickedCity;
                });
                _runSearch();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('تطبيق', style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── اختيار رينج السعر ───────────────────────────────────
  Future<void> _showPriceDialog() async {
    final minCtrl =
        TextEditingController(text: _minPrice != null ? _minPrice!.toStringAsFixed(0) : '');
    final maxCtrl =
        TextEditingController(text: _maxPrice != null ? _maxPrice!.toStringAsFixed(0) : '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('نطاق السعر (جنيه/ساعة)',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: minCtrl,
                keyboardType: TextInputType.number,
                style: GoogleFonts.cairo(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'من',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: maxCtrl,
                keyboardType: TextInputType.number,
                style: GoogleFonts.cairo(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'إلى',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _minPrice = double.tryParse(minCtrl.text.trim());
                _maxPrice = double.tryParse(maxCtrl.text.trim());
              });
              _runSearch();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('تطبيق', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── اختيار حد أدنى للتقييم ─────────────────────────────
  Future<void> _showRatingDialog() async {
    int localStars = _minStars == 0 ? 3 : _minStars;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('أقل تقييم',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (i) {
              final starIndex = i + 1;
              return GestureDetector(
                onTap: () => setLocal(() => localStars = starIndex),
                child: Icon(
                  starIndex <= localStars ? Icons.star_rounded : Icons.star_border_rounded,
                  color: AppColors.warning,
                  size: 34,
                ),
              );
            }),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _minStars = 0);
                _runSearch();
              },
              child: Text('مسح', style: GoogleFonts.cairo(color: AppColors.textGrey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _minStars = localStars);
                _runSearch();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('تطبيق', style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── حجز سريع من الكارت ────────────────────────────────
  Future<void> _quickBook(String nurseId, String nurseLabel) async {
    final confirmed = await _showConfirmDialog(nurseLabel);
    if (!confirmed) return;
    try {
      final result = await BookingApiService.bookNurse(nurseId);
      if (!mounted) return;
      final ok = result['success'] == true;
      _snack(
        result['message']?.toString() ??
            (ok ? '✓ تم إرسال طلب الحجز لـ $nurseLabel' : 'فشل إرسال الطلب'),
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
      _snack('حدث خطأ: ${msg.replaceAll('Exception: ', '')}', AppColors.error);
    }
  }

  Future<bool> _showConfirmDialog(String nurseName) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('تأكيد الحجز',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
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
                      const Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(nurseName,
                            style: GoogleFonts.cairo(
                                fontSize: 14, color: AppColors.textDark, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('هل تريد إرسال طلب الحجز لهذا الممرض/ة؟',
                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.textGrey),
                    textAlign: TextAlign.center),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.textGrey)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('تأكيد', style: GoogleFonts.cairo(color: Colors.white)),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
        title: Text('ابحث عن ممرض/ة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.textDark, fontSize: 20)),
        actions: [
          IconButton(
            tooltip: 'إعادة ضبط الفلاتر',
            onPressed: _initialLoading ? null : _resetFilters,
            icon: const Icon(Icons.filter_alt_off_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: _initialLoading
          ? const LoadingWidget()
          : Column(
              children: [
                _buildSearchPanel(),
                Expanded(child: _buildResults()),
              ],
            ),
    );
  }

  Widget _buildSearchPanel() {
    final govLabel = _governorateAr ?? 'كل المحافظات';
    final cityLabel = _selectedCity;
    final priceLabel = (_minPrice != null || _maxPrice != null)
        ? '${_minPrice?.toStringAsFixed(0) ?? '0'} - ${_maxPrice?.toStringAsFixed(0) ?? '∞'}'
        : 'السعر';
    final ratingLabel = _minStars > 0 ? 'تقييم $_minStars+' : 'التقييم';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: GoogleFonts.cairo(fontSize: 13),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _runSearch(),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الممرض/ة...',
                    hintStyle: GoogleFonts.cairo(color: AppColors.textGrey, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                    suffixIcon: ValueListenableBuilder(
                      valueListenable: _nameController,
                      builder: (_, val, __) => val.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textGrey),
                              onPressed: () {
                                _nameController.clear();
                                _runSearch();
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                    filled: true,
                    fillColor: AppColors.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.divider)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.divider)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _isLoading ? null : () => _runSearch(),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    gradient: _isLoading
                        ? null
                        : const LinearGradient(colors: [AppColors.primary, AppColors.accent]),
                    color: _isLoading ? AppColors.divider : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text('بحث',
                            style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: cityLabel != null && cityLabel.isNotEmpty
                      ? '$govLabel، $cityLabel'
                      : govLabel,
                  icon: Icons.map_rounded,
                  active: _governorateAr != null || _selectedCity != null,
                  trailing: Icons.keyboard_arrow_down_rounded,
                  onTap: _showGovernorateDialog,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: priceLabel,
                  icon: Icons.payments_rounded,
                  active: _minPrice != null || _maxPrice != null,
                  trailing: Icons.keyboard_arrow_down_rounded,
                  onTap: _showPriceDialog,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: ratingLabel,
                  icon: Icons.star_rounded,
                  active: _minStars > 0,
                  trailing: Icons.keyboard_arrow_down_rounded,
                  onTap: _showRatingDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_isLoading) return const LoadingWidget();
    if (_error != null) return ErrorState(message: _error!, onRetry: () => _runSearch());
    if (_nurses.isEmpty) {
      return const EmptyState(
        message: 'لا توجد نتائج\nجرب تغيير معايير البحث',
        icon: Icons.person_search_rounded, title: '', subtitle: '',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Text('${_nurses.length} نتيجة',
                  style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: _nurses.length,
            itemBuilder: (ctx, i) {
              final nurse = _nurses[i] as Map<String, dynamic>;
              final id = nurse['id']?.toString() ?? '';
              return _NurseCard(
                nurse: nurse,
                // ✅ فتح صفحة الممرض/ة على تاب "حجز موعد" مباشرة
                onBook: id.isEmpty
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PatientNurseHubScreen(
                              nurseId: id,
                              initialTabIndex: 2, // يفتح على "حجز موعد"
                            ),
                          ),
                        ),
                onTapDetails: id.isEmpty
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PatientNurseHubScreen(
                              nurseId: id,
                              initialTabIndex: 2, // يفتح على "حجز موعد"
                            ),
                          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? AppColors.primary : AppColors.divider, width: active ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? AppColors.primary : AppColors.textGrey),
            const SizedBox(width: 5),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppColors.primary : AppColors.textGrey)),
            if (trailing != null) ...[
              const SizedBox(width: 2),
              Icon(trailing, size: 14, color: active ? AppColors.primary : AppColors.textGrey),
            ],
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// NURSE CARD WIDGET — بيانات البحث الأساسية + تفاصيل إضافية
// (تقييم / عنوان / مستشفى / خبرة) بتتجاب بنداء إضافي لكل كارت
// ════════════════════════════════════════════════════════

class _NurseCard extends StatefulWidget {
  final Map<String, dynamic> nurse;
  final VoidCallback? onBook;
  final VoidCallback? onTapDetails;

  const _NurseCard({required this.nurse, this.onBook, this.onTapDetails});

  @override
  State<_NurseCard> createState() => _NurseCardState();
}

class _NurseCardState extends State<_NurseCard> {
  Map<String, dynamic>? _extraDetails;
  bool _loadingExtra = true;

  @override
  void initState() {
    super.initState();
    _loadExtraDetails();
  }

  Future<void> _loadExtraDetails() async {
    final id = widget.nurse['id']?.toString();
    if (id == null || id.isEmpty) {
      if (mounted) setState(() => _loadingExtra = false);
      return;
    }
    try {
      final details = await BookingApiService.getNurseDetailsById(id);
      if (!mounted) return;
      setState(() {
        _extraDetails = details;
        _loadingExtra = false;
      });
    } catch (_) {
      // لو فشل النداء الإضافي، الكارت يفضل شغال بالحقول الأساسية بس
      if (!mounted) return;
      setState(() => _loadingExtra = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nurse = widget.nurse;
    final userName = nurse['userName']?.toString() ?? 'ممرض/ة';
    final gender = nurse['gender']?.toString() ?? '';
    final age = nurse['age']?.toString() ?? '';
    final price = (nurse['pricePerHours'] as num?)?.toDouble() ?? 0.0;
    final specialty = nurse['nurseSpecialty']?.toString() ?? '';
    final imgUrl = nurse['img']?.toString();

    // ── الحقول الإضافية (من getNurseDetailsById) ──
    final extra = _extraDetails;
    final rating = (extra?['rattingAverage'] as num?)?.toDouble() ?? 0.0;
    final workAt = extra?['workAt']?.toString() ?? '';
    final experience = extra?['experence']?.toString() ?? '';
    final address = extra?['address']?.toString() ?? '';
    final city = extra?['city']?.toString() ?? '';
    final gov = extra?['governorate']?.toString() ?? '';
    final location = [address, city, gov].where((s) => s.isNotEmpty).join(' - ');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onTapDetails,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    backgroundImage: imgUrl != null && imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                    child: (imgUrl == null || imgUrl.isEmpty)
                        ? Icon(
                            gender.toLowerCase() == 'female' ? Icons.woman_rounded : Icons.man_rounded,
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
                        Text(userName,
                            style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textDark)),
                        if (specialty.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              PatientNurseConstants.specialtyLabel(specialty),
                              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // ── التقييم لو اتحمّل ──
                  if (rating > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(rating.toStringAsFixed(1),
                              style: GoogleFonts.cairo(
                                  fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.warning)),
                          const SizedBox(width: 2),
                          const Icon(Icons.star_rounded, color: AppColors.warning, size: 14),
                        ],
                      ),
                    )
                  else if (_loadingExtra)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 1.6, color: Color.fromARGB(255, 18, 97, 243)),
                    )
                  else
                    const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textGrey),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  if (age.isNotEmpty)
                    _InfoChip(icon: Icons.cake_rounded, label: '$age سنة', color: AppColors.primary),
                  if (price > 0)
                    _InfoChip(
                        icon: Icons.payments_rounded,
                        label: '${price.toStringAsFixed(0)} جنيه/ساعة',
                        color: AppColors.success),
                  if (experience.isNotEmpty)
                    _InfoChip(
                        icon: Icons.timeline_rounded,
                        label: '$experience سنة خبرة',
                        color: AppColors.accent),
                ],
              ),
              if (workAt.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.local_hospital_rounded, size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(workAt,
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
                          overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
              if (location.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(location,
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textGrey),
                          overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              // ✅ الزرار بقى بخلفية زرقاء مليانة (بدل الأبيض اللي كان بيبان رصاصي لأنه كان
              // من غير onPressed فبيتعامل معاه كـ disabled). دلوقتي متوصل بـ onBook فعليًا.
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: widget.onBook,
                  icon: const Icon(Icons.send_rounded, size: 16, color: Colors.white),
                  label: Text('احجز الآن',
                      style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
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

  const _InfoChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.cairo(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}