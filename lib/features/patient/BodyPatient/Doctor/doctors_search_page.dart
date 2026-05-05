// // lib/features/patient/BodyPatient/Doctor/doctors_search_page.dart

// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

// // ══════════════════════════════════════════════════════════════
// // DOCTOR SEARCH PAGE
// // ══════════════════════════════════════════════════════════════
// class DoctorSearchPage extends StatefulWidget {
//   const DoctorSearchPage({super.key});

//   @override
//   State<DoctorSearchPage> createState() => _DoctorSearchPageState();
// }

// class _DoctorSearchPageState extends State<DoctorSearchPage> {
//   final TextEditingController _nameController = TextEditingController();

//   String? _selectedSpecializationId;
//   String? _selectedSpecializationName;
//   String? _selectedGovernorate;
//   String? _selectedCity;
//   String? _selectedRateDisplay;
//   String? _selectedRateApi;

//   List<SpecializationModel> _specializations = [];
//   List<DoctorFromApi>       _searchResults   = [];

//   bool _isLoadingSpecs = false;
//   bool _isSearching    = false;
//   bool _hasSearched    = false;
//   int  _currentPage    = 1;

//   // ── filter chip المحدد (بيأثر على ترتيب النتايج عرضاً فقط) ──
//   String _selectedFilter = 'الكل';

//   static const Map<String, String> _rateMap = {
//     '⭐ 1':          'One',
//     '⭐⭐ 2':        'Two',
//     '⭐⭐⭐ 3':      'Three',
//     '⭐⭐⭐⭐ 4':    'Four',
//     '⭐⭐⭐⭐⭐ 5':  'Five',
//   };

//   @override
//   void initState() {
//     super.initState();
//     _loadSpecializations();
//   }

//   @override
//   void dispose() {
//     _nameController.dispose();
//     super.dispose();
//   }

//   // ── تحميل التخصصات ──────────────────────────────────────
//   Future<void> _loadSpecializations() async {
//     setState(() => _isLoadingSpecs = true);
//     try {
//       final specs = await MedixApiService.getSpecializations();
//       if (mounted) setState(() => _specializations = specs);
//     } catch (e) {
//       if (mounted) _showSnackBar('فشل تحميل التخصصات', Colors.red);
//     } finally {
//       if (mounted) setState(() => _isLoadingSpecs = false);
//     }
//   }

//   // ── البحث ───────────────────────────────────────────────
//   Future<void> _search({int page = 1}) async {
//     if (_selectedSpecializationId == null) {
//       _showSnackBar('يرجى اختيار التخصص', Colors.orange);
//       return;
//     }
//     if (_selectedGovernorate == null) {
//       _showSnackBar('يرجى اختيار المحافظة', Colors.orange);
//       return;
//     }
//     if (_selectedCity == null) {
//       _showSnackBar('يرجى اختيار المدينة', Colors.orange);
//       return;
//     }

//     setState(() { _isSearching = true; _currentPage = page; });

//     try {
//       final doctors = await MedixApiService.searchDoctors(
//         specializationId: _selectedSpecializationId!,
//         governorate:      _selectedGovernorate!,
//         city:             _selectedCity!,
//         name:             _nameController.text.trim().isEmpty
//                               ? null : _nameController.text.trim(),
//         rate:             _selectedRateApi,
//         page:             page,
//       );

//       if (!mounted) return;
//       setState(() { _searchResults = doctors; _hasSearched = true; });
//       if (doctors.isEmpty) _showSnackBar('لا توجد نتائج مطابقة', Colors.orange);
//     } catch (e) {
//       if (mounted) {
//         _showSnackBar('حدث خطأ أثناء البحث', Colors.red);
//         setState(() { _searchResults = []; _hasSearched = true; });
//       }
//     } finally {
//       if (mounted) setState(() => _isSearching = false);
//     }
//   }

//   void _showSnackBar(String msg, Color color) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content:         Text(msg, style: GoogleFonts.cairo()),
//       backgroundColor: color,
//       duration:        const Duration(seconds: 3),
//     ));
//   }

//   void _resetSearch() {
//     setState(() {
//       _nameController.clear();
//       _selectedSpecializationId   = null;
//       _selectedSpecializationName = null;
//       _selectedGovernorate        = null;
//       _selectedCity               = null;
//       _selectedRateDisplay        = null;
//       _selectedRateApi            = null;
//       _searchResults              = [];
//       _hasSearched                = false;
//       _currentPage                = 1;
//       _selectedFilter             = 'الكل';
//     });
//   }

//   // ── ترتيب النتايج بحسب الـ filter chip ──────────────────
//   List<DoctorFromApi> get _sortedResults {
//     final list = List<DoctorFromApi>.from(_searchResults);
//     switch (_selectedFilter) {
//       case 'الأعلى تقييماً':
//         list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
//         break;
//       case 'الأقرب':
//         list.sort((a, b) => a.city.compareTo(b.city));
//         break;
//       case 'الكل':
//       default:
//         list.sort((a, b) => b.rattingAverage.compareTo(a.rattingAverage));
//         break;
//     }
//     return list;
//   }

//   // ══════════════════════════════════════════════════════════
//   // BUILD
//   // ══════════════════════════════════════════════════════════
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // ── Header أزرق (من DoctorsListPage) ───────────
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: const BoxDecoration(
//                 color: Color(0xFF0165FB),
//                 borderRadius: BorderRadius.only(
//                   bottomLeft:  Radius.circular(20),
//                   bottomRight: Radius.circular(20),
//                 ),
//               ),
//               child: Column(
//                 children: [
//                   // العنوان + زر رجوع
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       IconButton(
//                         icon:      const Icon(Icons.arrow_forward_ios, color: Colors.white),
//                         onPressed: () => Navigator.pop(context),
//                       ),
//                       Expanded(
//                         child: Text(
//                           'البحث عن دكتور',
//                           style: GoogleFonts.cairo(
//                             fontSize:   20,
//                             fontWeight: FontWeight.bold,
//                             color:      Colors.white,
//                           ),
//                           textAlign: TextAlign.center,
//                         ),
//                       ),
//                       // زر مسح في اليسار
//                       if (_hasSearched)
//                         TextButton(
//                           onPressed: _resetSearch,
//                           child: Text('مسح',
//                               style: GoogleFonts.cairo(
//                                   color: Colors.white,
//                                   fontWeight: FontWeight.bold)),
//                         )
//                       else
//                         const SizedBox(width: 48),
//                     ],
//                   ),
//                   const SizedBox(height: 16),

//                   // ── Search Bar (اسم الدكتور) ──
//                   TextField(
//                     controller: _nameController,
//                     textAlign:  TextAlign.right,
//                     style:      GoogleFonts.cairo(fontSize: 16),
//                     decoration: InputDecoration(
//                       hintText:  'ابحث عن طبيب (الاسم، المنطقة...)',
//                       hintStyle: GoogleFonts.cairo(
//                           color: Colors.grey[400], fontSize: 14),
//                       prefixIcon: const Icon(Icons.search, color: Colors.grey),
//                       suffixIcon: _nameController.text.isNotEmpty
//                           ? IconButton(
//                               icon:      const Icon(Icons.clear, color: Colors.grey),
//                               onPressed: () => setState(() => _nameController.clear()),
//                             )
//                           : null,
//                       filled:    true,
//                       fillColor: Colors.white,
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         borderSide:   BorderSide.none,
//                       ),
//                       contentPadding:
//                           const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                     ),
//                   ),
//                   const SizedBox(height: 12),

//                   // ── فلاتر الـ dropdowns ──
//                   _buildDropdownsRow(),
//                   const SizedBox(height: 12),

//                   // ── زر البحث ──
//                   SizedBox(
//                     width:  double.infinity,
//                     height: 48,
//                     child: ElevatedButton.icon(
//                       onPressed: _isSearching ? null : () => _search(page: 1),
//                       icon: _isSearching
//                           ? const SizedBox(
//                               width: 20, height: 20,
//                               child: CircularProgressIndicator(
//                                   color: Colors.white, strokeWidth: 2),
//                             )
//                           : const Icon(Icons.search, color: Colors.white),
//                       label: Text(
//                         _isSearching ? 'جاري البحث...' : 'بحث',
//                         style: GoogleFonts.cairo(
//                             fontSize: 16, fontWeight: FontWeight.bold,
//                             color: Colors.white),
//                       ),
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.white.withOpacity(0.25),
//                         foregroundColor: Colors.white,
//                         elevation:       0,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12)),
//                         side: const BorderSide(color: Colors.white54, width: 1.5),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             // ── Filter Chips (من DoctorsListPage) ───────────
//             Container(
//               padding: const EdgeInsets.symmetric(vertical: 12),
//               child: SingleChildScrollView(
//                 scrollDirection: Axis.horizontal,
//                 reverse:         true,
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Row(children: [
//                   _buildFilterChip('الأعلى تقييماً'),
//                   _buildFilterChip('الأقرب'),
//                   _buildFilterChip('الكل'),
//                 ]),
//               ),
//             ),

//             // ── عدد النتايج ──────────────────────────────────
//             if (_hasSearched && !_isSearching)
//               Container(
//                 padding:   const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 alignment: Alignment.centerRight,
//                 child: Text(
//                   'النتائج (${_sortedResults.length} طبيب)',
//                   style: GoogleFonts.cairo(
//                       fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
//                 ),
//               ),

//             // ── النتايج ──────────────────────────────────────
//             Expanded(child: _buildResults()),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── Dropdowns داخل الهيدر ─────────────────────────────────
//   Widget _buildDropdownsRow() {
//     return Column(children: [
//       // التخصص
//       _isLoadingSpecs
//           ? const SizedBox(
//               height: 50,
//               child: Center(child: CircularProgressIndicator(color: Colors.white)))
//           : _buildHeaderDropdown(
//               value:     _selectedSpecializationName,
//               hint:      'اختر التخصص *',
//               icon:      Icons.medical_services_outlined,
//               items:     _specializations.map((s) => s.name).toList(),
//               onChanged: (val) {
//                 if (val == null) return;
//                 final found = _specializations.where((s) => s.name == val).toList();
//                 setState(() {
//                   _selectedSpecializationName = val;
//                   _selectedSpecializationId   = found.isNotEmpty ? found.first.id : null;
//                 });
//               },
//             ),
//       const SizedBox(height: 8),

//       // المحافظة + المدينة في Row
//       Row(children: [
//         Expanded(
//           child: _buildHeaderDropdown(
//             value:     _selectedGovernorate,
//             hint:      'المحافظة *',
//             icon:      Icons.location_on_outlined,
//             items:     GovernorateCities.getAllGovernorates(),
//             onChanged: (val) => setState(() {
//               _selectedGovernorate = val;
//               _selectedCity        = null;
//             }),
//           ),
//         ),
//         const SizedBox(width: 8),
//         Expanded(
//           child: _buildHeaderDropdown(
//             value:     _selectedCity,
//             hint:      _selectedGovernorate == null ? 'المحافظة أولاً' : 'المدينة *',
//             icon:      Icons.location_city_outlined,
//             items:     _selectedGovernorate == null
//                 ? [] : GovernorateCities.getCities(_selectedGovernorate!),
//             onChanged: _selectedGovernorate == null
//                 ? null
//                 : (val) => setState(() => _selectedCity = val),
//           ),
//         ),
//       ]),
//       const SizedBox(height: 8),

//       // التقييم
//       _buildHeaderDropdown(
//         value:     _selectedRateDisplay,
//         hint:      'التقييم (اختياري)',
//         icon:      Icons.star_outline,
//         items:     _rateMap.keys.toList(),
//         onChanged: (val) => setState(() {
//           _selectedRateDisplay = val;
//           _selectedRateApi     = val != null ? _rateMap[val] : null;
//         }),
//       ),
//     ]);
//   }

//   // ── Results ───────────────────────────────────────────────
//   Widget _buildResults() {
//     if (_isSearching) {
//       return const Center(child: CircularProgressIndicator(color: Color(0xFF0165FB)));
//     }

//     if (!_hasSearched) {
//       return Center(
//         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//           Icon(Icons.search, size: 80, color: Colors.grey.shade200),
//           const SizedBox(height: 12),
//           Text('ابحث عن دكتور الآن',
//               style: GoogleFonts.cairo(color: Colors.grey, fontSize: 15)),
//         ]),
//       );
//     }

//     if (_sortedResults.isEmpty) {
//       return Center(
//         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//           Icon(Icons.person_search, size: 80, color: Colors.grey.shade300),
//           const SizedBox(height: 12),
//           Text('لا يوجد أطباء',
//               style: GoogleFonts.cairo(
//                   fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[600])),
//           const SizedBox(height: 8),
//           Text('حاول البحث بكلمات مختلفة',
//               style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[500])),
//         ]),
//       );
//     }

//     return Column(children: [
//       Expanded(
//         child: RefreshIndicator(
//           onRefresh: () => _search(page: _currentPage),
//           child: ListView.builder(
//             padding:     const EdgeInsets.symmetric(horizontal: 16),
//             itemCount:   _sortedResults.length,
//             itemBuilder: (context, i) => _buildDoctorCard(_sortedResults[i]),
//           ),
//         ),
//       ),
//       _buildPagination(),
//     ]);
//   }

//   // ── Doctor Card (من DoctorsListPage بالظبط) ───────────────
//   Widget _buildDoctorCard(DoctorFromApi doctor) {
//     return Card(
//       margin:      const EdgeInsets.only(bottom: 16),
//       elevation:   5,
//       shadowColor: Colors.black.withOpacity(0.9),
//       color:       Colors.white,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: InkWell(
//         onTap:        () {},
//         borderRadius: BorderRadius.circular(16),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(children: [
//             // ── القسم العلوي ────────────────────────────────
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // يسار — التقييم + متاح/مشغول
//                 Column(children: [
//                   // Rating
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 10, vertical: 6),
//                     decoration: BoxDecoration(
//                       color:        Colors.amber.withOpacity(0.15),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Row(mainAxisSize: MainAxisSize.min, children: [
//                       Text(
//                         doctor.rattingAverage.toStringAsFixed(1),
//                         style: GoogleFonts.cairo(
//                             fontSize: 15, fontWeight: FontWeight.bold,
//                             color: Colors.black87),
//                       ),
//                       const SizedBox(width: 4),
//                       const Icon(Icons.star, size: 18, color: Colors.amber),
//                     ]),
//                   ),
//                 ]),

//                 const SizedBox(width: 16),

//                 // وسط — معلومات الدكتور
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.end,
//                     children: [
//                       Text(
//                         'د. ${doctor.fullName}',
//                         style: GoogleFonts.cairo(
//                             fontSize: 17, fontWeight: FontWeight.bold,
//                             color: Colors.black87),
//                         textAlign: TextAlign.right,
//                       ),
//                       const SizedBox(height: 6),
//                       // Degree / specialty
//                       if (doctor.degree?.isNotEmpty == true)
//                         Row(mainAxisAlignment: MainAxisAlignment.end, children: [
//                           Flexible(
//                             child: Text(
//                               doctor.degree!,
//                               style: GoogleFonts.cairo(
//                                   fontSize: 13, color: const Color(0xFF0165FB),
//                                   fontWeight: FontWeight.w600),
//                               textAlign: TextAlign.right,
//                             ),
//                           ),
//                           const SizedBox(width: 4),
//                           const Icon(Icons.medical_services_rounded,
//                               size: 16, color: Color(0xFF0165FB)),
//                         ]),
//                       const SizedBox(height: 6),
//                       // المدينة
//                       if (doctor.city.isNotEmpty)
//                         Row(mainAxisAlignment: MainAxisAlignment.end, children: [
//                           Flexible(
//                             child: Text(
//                               doctor.city,
//                               style: GoogleFonts.cairo(
//                                   fontSize: 12, color: Colors.grey[600]),
//                               textAlign: TextAlign.right,
//                             ),
//                           ),
//                           const SizedBox(width: 4),
//                           Icon(Icons.location_on_rounded,
//                               size: 14, color: Colors.grey[600]),
//                         ]),
//                       const SizedBox(height: 6),
//                       // الخبرة
//                       if (doctor.experence?.isNotEmpty == true)
//                         Row(mainAxisAlignment: MainAxisAlignment.end, children: [
//                           Text(
//                             '${doctor.experence} خبرة',
//                             style: GoogleFonts.cairo(
//                                 fontSize: 12, color: Colors.grey[600]),
//                           ),
//                           const SizedBox(width: 4),
//                           Icon(Icons.work_history_rounded,
//                               size: 14, color: Colors.grey[600]),
//                         ]),
//                     ],
//                   ),
//                 ),

//                 const SizedBox(width: 16),

//                 // يمين — صورة الدكتور
//                 Container(
//                   width:  80,
//                   height: 80,
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(16),
//                     gradient: LinearGradient(
//                       begin:  Alignment.topLeft,
//                       end:    Alignment.bottomRight,
//                       colors: [
//                         const Color(0xFF0165FB).withOpacity(0.1),
//                         Colors.grey[200]!,
//                       ],
//                     ),
//                     border: Border.all(
//                         color: const Color(0xFF0165FB).withOpacity(0.2), width: 2),
//                     boxShadow: [
//                       BoxShadow(
//                           color:      Colors.black.withOpacity(0.05),
//                           blurRadius: 8,
//                           offset:     const Offset(0, 2)),
//                     ],
//                     image: (doctor.img?.isNotEmpty == true)
//                         ? DecorationImage(
//                             image: NetworkImage(doctor.img!),
//                             fit:   BoxFit.cover,
//                           )
//                         : null,
//                   ),
//                   child: (doctor.img?.isNotEmpty != true)
//                       ? Icon(Icons.person_rounded,
//                             size: 45, color: Colors.grey[400])
//                       : null,
//                 ),
//               ],
//             ),

//             const SizedBox(height: 16),

//             // خط فاصل بالـ gradient
//             Container(
//               height: 1,
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(colors: [
//                   Colors.transparent,
//                   Colors.grey[300]!,
//                   Colors.transparent,
//                 ]),
//               ),
//             ),

//             const SizedBox(height: 16),

//             // ── القسم السفلي — زر الحجز فقط (مفيش consultationFee في DoctorFromApi) ──
//             Row(children: [
//               Expanded(
//                 child: ElevatedButton(
//                   onPressed: () {},
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF0165FB),
//                     foregroundColor: Colors.white,
//                     padding:         const EdgeInsets.symmetric(vertical: 14),
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12)),
//                     elevation:   0,
//                     shadowColor: const Color(0xFF0165FB).withOpacity(0.3),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text('حجز موعد',
//                           style: GoogleFonts.cairo(
//                               fontSize: 15, fontWeight: FontWeight.bold)),
//                       const SizedBox(width: 6),
//                       const Icon(Icons.calendar_month_rounded, size: 18),
//                     ],
//                   ),
//                 ),
//               ),
//               // لو DoctorFromApi عندها consultationFee في الـ API بعدين هنضيفها هنا
//             ]),
//           ]),
//         ),
//       ),
//     );
//   }

//   // ── Pagination ────────────────────────────────────────────
//   Widget _buildPagination() {
//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//         IconButton(
//           icon:      const Icon(Icons.chevron_left),
//           onPressed: _currentPage > 1
//               ? () => _search(page: _currentPage - 1) : null,
//         ),
//         Text('صفحة $_currentPage', style: GoogleFonts.cairo()),
//         IconButton(
//           icon:      const Icon(Icons.chevron_right),
//           onPressed: _searchResults.length >= 10
//               ? () => _search(page: _currentPage + 1) : null,
//         ),
//       ]),
//     );
//   }

//   // ── Helper: Dropdown بتصميم الهيدر الأبيض ────────────────
//   Widget _buildHeaderDropdown({
//     required String?                  value,
//     required String                   hint,
//     required IconData                 icon,
//     required List<String>             items,
//     required void Function(String?)? onChanged,
//   }) {
//     final validValue = items.contains(value) ? value : null;
//     return DropdownButtonFormField<String>(
//       value:   validValue,
//       items:   items.map((e) => DropdownMenuItem(
//         value: e,
//         child: Text(e, style: GoogleFonts.cairo(fontSize: 13)),
//       )).toList(),
//       onChanged:  onChanged,
//       decoration: InputDecoration(
//         hintText:   hint,
//         hintStyle:  GoogleFonts.cairo(color: Colors.grey[400], fontSize: 13),
//         prefixIcon: Icon(icon, color: Colors.grey),
//         filled:     true,
//         fillColor:  Colors.white,
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide:   BorderSide.none,
//         ),
//         contentPadding:
//             const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
//       ),
//       dropdownColor: Colors.white,
//       isExpanded:    true,
//     );
//   }

//   // ── Filter Chip (من DoctorsListPage بالظبط) ───────────────
//   Widget _buildFilterChip(String label) {
//     final isSelected = _selectedFilter == label;
//     return Padding(
//       padding: const EdgeInsets.only(left: 8),
//       child: FilterChip(
//         label: Text(
//           label,
//           style: GoogleFonts.cairo(
//             fontSize:   14,
//             fontWeight: FontWeight.w600,
//             color:      isSelected ? Colors.white : Colors.black87,
//           ),
//         ),
//         selected:        isSelected,
//         onSelected:      (selected) {
//           if (selected) setState(() => _selectedFilter = label);
//         },
//         backgroundColor: Colors.grey[200],
//         selectedColor:   const Color(0xFF0165FB),
//         checkmarkColor:  Colors.white,
//         side:            BorderSide.none,
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//       ),
//     );
//   }
// }