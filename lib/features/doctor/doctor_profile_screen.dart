// // lib/features/doctor/doctor_profile_screen.dart
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
// import 'package:graduation_project/features/doctor/work_schedule_screen.dart';

// // ══════════════════════════════════════════════════════════════════
// // DOCTOR PROFILE SCREEN  —  GET /api/Doctor/Profile
// // ══════════════════════════════════════════════════════════════════

// class DoctorProfileScreen extends StatefulWidget {
//   const DoctorProfileScreen({Key? key}) : super(key: key);

//   @override
//   State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
// }

// class _DoctorProfileScreenState extends State<DoctorProfileScreen> {

//   static const Color _p  = Color(0xFF0165FB);
//   static const Color _pd = Color(0xFF0047C3);

//   Map<String, dynamic>? _profile;
//   bool _loading = true;

//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }

//   Future<void> _load() async {
//     setState(() => _loading = true);
//     final data = await MedixApiService.getDoctorProfile();
//     if (mounted) setState(() { _profile = data; _loading = false; });
//   }

//   String _val(String key) => _profile?[key]?.toString() ?? '—';

//   @override
//   Widget build(BuildContext context) => Directionality(
//     textDirection: TextDirection.rtl,
//     child: Scaffold(
//       backgroundColor: const Color(0xFFF3F6FF),
//       body: _loading
//           ? const Center(child: CircularProgressIndicator(color: _p))
//           : RefreshIndicator(
//               color: _p,
//               onRefresh: _load,
//               child: CustomScrollView(slivers: [
//                 _buildAppBar(),
//                 SliverPadding(
//                   padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
//                   sliver: SliverList(delegate: SliverChildListDelegate([
//                     _infoCard(),
//                     const SizedBox(height: 16),
//                     _clinicCard(),
//                     const SizedBox(height: 16),
//                     _bioCard(),
//                     const SizedBox(height: 16),
//                     _scheduleBtn(context),
//                     const SizedBox(height: 12),
//                     _logoutBtn(context),
//                   ])),
//                 ),
//               ]),
//             ),
//     ),
//   );

//   SliverAppBar _buildAppBar() => SliverAppBar(
//     expandedHeight: 230,
//     pinned: true,
//     backgroundColor: _pd,
//     elevation: 0,
//     automaticallyImplyLeading: false,
//     flexibleSpace: FlexibleSpaceBar(
//       background: Stack(fit: StackFit.expand, children: [
//         Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               colors: [Color(0xFF002FA7), Color(0xFF0165FB), Color(0xFF4D9FFF)],
//               begin: Alignment.topRight, end: Alignment.bottomLeft,
//             ),
//           ),
//         ),
//         Positioned(top: -40, right: -40,
//             child: Container(width: 180, height: 180,
//                 decoration: BoxDecoration(shape: BoxShape.circle,
//                     color: Colors.white.withOpacity(.05)))),
//         // Profile header
//         Positioned(bottom: 20, left: 0, right: 0,
//           child: Column(children: [
//             // Avatar
//             Container(
//               width: 80, height: 80,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.white.withOpacity(.6), width: 3),
//                 image: _profile?['img']?.toString().isNotEmpty == true
//                     ? DecorationImage(
//                         image: NetworkImage(_profile!['img'].toString()),
//                         fit: BoxFit.cover)
//                     : null,
//                 color: Colors.white.withOpacity(.2),
//               ),
//               child: _profile?['img']?.toString().isNotEmpty != true
//                   ? const Icon(Icons.person_rounded, size: 42, color: Colors.white70)
//                   : null,
//             ),
//             const SizedBox(height: 10),
//             Text(
//               'د. ${_val('fullName').replaceAll('_', ' ')}',
//               style: GoogleFonts.cairo(fontSize: 18,
//                   fontWeight: FontWeight.bold, color: Colors.white),
//             ),
//             if (_profile?['degree'] != null) ...[
//               const SizedBox(height: 4),
//               Text(_val('degree'), style: GoogleFonts.cairo(
//                   fontSize: 12, color: Colors.white.withOpacity(.8))),
//             ],
//             const SizedBox(height: 6),
//             Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//               const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
//               const SizedBox(width: 4),
//               Text(
//                 double.tryParse(_val('rattingAverage'))?.toStringAsFixed(1) ?? '—',
//                 style: GoogleFonts.cairo(fontSize: 13,
//                     color: Colors.white, fontWeight: FontWeight.w600),
//               ),
//             ]),
//           ]),
//         ),
//       ]),
//     ),
//   );

//   Widget _infoCard() => _Card(
//     title: 'المعلومات الشخصية',
//     icon:  Icons.person_outline_rounded,
//     child: Column(children: [
//       _Row(icon: Icons.email_outlined,       label: 'البريد الإلكتروني', value: _val('email')),
//       _Div(),
//       _Row(icon: Icons.phone_outlined,       label: 'الهاتف',           value: _val('phone')),
//       _Div(),
//       _Row(icon: Icons.wc_rounded,           label: 'الجنس',            value: _genderAr(_val('gender'))),
//       _Div(),
//       _Row(icon: Icons.cake_outlined,        label: 'العمر',            value: '${_val('age')} سنة'),
//       _Div(),
//       _Row(icon: Icons.location_on_outlined, label: 'المدينة',          value: _val('city')),
//       _Div(),
//       _Row(icon: Icons.home_outlined,        label: 'العنوان',          value: _val('address')),
//     ]),
//   );

//   Widget _clinicCard() => _Card(
//     title: 'بيانات العيادة',
//     icon:  Icons.local_hospital_outlined,
//     child: Column(children: [
//       _Row(icon: Icons.work_outline_rounded,    label: 'الخبرة',  value: _val('experence')),
//       _Div(),
//       _Row(icon: Icons.school_outlined,         label: 'الدرجة العلمية', value: _val('degree')),
//       if ((_profile?['clincNumbers'] as List?)?.isNotEmpty == true) ...[
//         _Div(),
//         _Row(
//           icon:  Icons.phone_in_talk_outlined,
//           label: 'أرقام العيادة',
//           value: (_profile!['clincNumbers'] as List).join(' — '),
//         ),
//       ],
//     ]),
//   );

//   Widget _bioCard() {
//     final bio = _val('bio');
//     if (bio == '—') return const SizedBox.shrink();
//     return _Card(
//       title: 'نبذة عني',
//       icon:  Icons.info_outline_rounded,
//       child: Text(bio, style: GoogleFonts.cairo(
//           fontSize: 13, color: Colors.grey[700], height: 1.7),
//           textAlign: TextAlign.right),
//     );
//   }

//   Widget _scheduleBtn(BuildContext context) => SizedBox(
//     width: double.infinity, height: 52,
//     child: DecoratedBox(
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//             colors: [Color(0xFF0047C3), Color(0xFF0165FB), Color(0xFF4D9FFF)]),
//         borderRadius: BorderRadius.circular(14),
//         boxShadow: [BoxShadow(color: _p.withOpacity(.35),
//             blurRadius: 14, offset: const Offset(0, 5))],
//       ),
//       child: ElevatedButton.icon(
//         onPressed: () => Navigator.push(context,
//             MaterialPageRoute(builder: (_) => const WorkScheduleScreen())),
//         icon:  const Icon(Icons.schedule_rounded, color: Colors.white, size: 20),
//         label: Text('إدارة جدول العمل', style: GoogleFonts.cairo(
//             fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//         ),
//       ),
//     ),
//   );

//   Widget _logoutBtn(BuildContext context) => SizedBox(
//     width: double.infinity, height: 52,
//     child: OutlinedButton.icon(
//       onPressed: () async {
//         await MedixApiService.logout();
//         if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
//       },
//       icon:  Icon(Icons.logout_rounded, color: Colors.red.shade600, size: 20),
//       label: Text('تسجيل الخروج', style: GoogleFonts.cairo(
//           fontSize: 15, fontWeight: FontWeight.bold, color: Colors.red.shade600)),
//       style: OutlinedButton.styleFrom(
//         side: BorderSide(color: Colors.red.shade300, width: 1.5),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//       ),
//     ),
//   );

//   String _genderAr(String g) {
//     switch (g.toLowerCase()) {
//       case 'male':   return 'ذكر';
//       case 'female': return 'أنثى';
//       default:       return g;
//     }
//   }
// }

// // ══════════════════════════════════════════════════════════════════
// // SHARED CARD WIDGETS
// // ══════════════════════════════════════════════════════════════════

// class _Card extends StatelessWidget {
//   final String   title;
//   final IconData icon;
//   final Widget   child;
//   const _Card({required this.title, required this.icon, required this.child});

//   static const Color _p  = Color(0xFF0165FB);
//   static const Color _pd = Color(0xFF0047C3);

//   @override
//   Widget build(BuildContext context) => Container(
//     padding: const EdgeInsets.all(18),
//     decoration: BoxDecoration(
//       color: Colors.white, borderRadius: BorderRadius.circular(18),
//       boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05),
//           blurRadius: 14, offset: const Offset(0, 3))],
//     ),
//     child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
//       Row(mainAxisAlignment: MainAxisAlignment.end, children: [
//         Text(title, style: GoogleFonts.cairo(
//             fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
//         const SizedBox(width: 8),
//         Container(
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             gradient: const LinearGradient(colors: [_pd, _p]),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Icon(icon, size: 15, color: Colors.white),
//         ),
//       ]),
//       Divider(color: Colors.grey.shade100, height: 20, thickness: 1.2),
//       child,
//     ]),
//   );
// }

// class _Row extends StatelessWidget {
//   final IconData icon;
//   final String   label, value;
//   const _Row({required this.icon, required this.label, required this.value});

//   static const Color _p = Color(0xFF0165FB);

//   @override
//   Widget build(BuildContext context) => Padding(
//     padding: const EdgeInsets.symmetric(vertical: 8),
//     child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
//       Expanded(child: Text(value, style: GoogleFonts.cairo(
//           fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
//           textAlign: TextAlign.right)),
//       const SizedBox(width: 12),
//       Column(children: [
//         Container(
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//               color: _p.withOpacity(.1), borderRadius: BorderRadius.circular(8)),
//           child: Icon(icon, size: 14, color: _p),
//         ),
//         const SizedBox(height: 2),
//         Text(label, style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500])),
//       ]),
//     ]),
//   );
// }

// class _Div extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) =>
//       Divider(color: Colors.grey.shade100, height: 1, thickness: 1);
// }