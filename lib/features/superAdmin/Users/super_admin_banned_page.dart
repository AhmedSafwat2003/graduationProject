// lib/features/super_admin/dashboard/super_admin_banned_page.dart
// ─── صفحة المحظورين — رفع الحظر ─────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class BannedUsersPage extends StatefulWidget {
  const BannedUsersPage({super.key});

  @override
  State<BannedUsersPage> createState() => _BannedUsersPageState();
}

class _BannedUsersPageState extends State<BannedUsersPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  List<DoctorModel>   _doctors    = [];
  List<PatientModel>  _patients   = [];
  List<NurseModel>    _nurses     = [];
  List<PharmacyModel> _pharmacies = [];
  bool                _loading    = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final r = await Future.wait([
      SuperAdminApi.getAllDoctors(),
      SuperAdminApi.getAllPatients(),
      SuperAdminApi.getAllNurses(),
      SuperAdminApi.getAllPharmacies(),
    ]);
    if (mounted) {
      setState(() {
        _doctors    = (r[0] as List<DoctorModel>)  .where((e) => e.isBanned).toList();
        _patients   = (r[1] as List<PatientModel>) .where((e) => e.isBanned).toList();
        _nurses     = (r[2] as List<NurseModel>)   .where((e) => e.isBanned).toList();
        _pharmacies = (r[3] as List<PharmacyModel>).where((e) => e.isBanned).toList();
        _loading    = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation:       0,
          centerTitle:     true,
          leading: IconButton(
            icon:     const Icon(Icons.arrow_back_ios_new_rounded, color: kPurple),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'المحظورون',
            style: GoogleFonts.cairo(
              fontSize:   18,
              fontWeight: FontWeight.w800,
              color:      const Color(0xFF1E1040),
            ),
          ),
          actions: [
            IconButton(
              icon:     const Icon(Icons.refresh_rounded, color: kPurple),
              onPressed: _load,
              tooltip:  'تحديث',
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: _loading
                ? const SizedBox.shrink()
                : TabBar(
                    controller:           _tab,
                    isScrollable:         true,
                    labelStyle:           GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 13),
                    unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12),
                    indicatorColor:       kRed,
                    labelColor:           kRed,
                    unselectedLabelColor: Colors.grey,
                    tabs: [
                      Tab(text: 'أطباء (${_doctors.length})'),
                      Tab(text: 'مرضى (${_patients.length})'),
                      Tab(text: 'ممرضون (${_nurses.length})'),
                      Tab(text: 'صيدليات (${_pharmacies.length})'),
                    ],
                  ),
          ),
        ),
        body: _loading
            ? const AppLoader()
            : TabBarView(
                controller: _tab,
                children: [
                  _BannedDoctorsList(
                    doctors:   _doctors,
                    onRefresh: _load,
                  ),
                  _BannedPatientsList(
                    patients:  _patients,
                    onRefresh: _load,
                  ),
                  _BannedNursesList(
                    nurses:    _nurses,
                    onRefresh: _load,
                  ),
                  _BannedPharmaciesList(
                    pharmacies: _pharmacies,
                    onRefresh:  _load,
                  ),
                ],
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED BANNER
// ─────────────────────────────────────────────────────────────────────────────
Widget _bannedHeader(int count, String type) {
  return Container(
    margin:  const EdgeInsets.fromLTRB(16, 16, 16, 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color:        kRed.withOpacity(0.07),
      borderRadius: BorderRadius.circular(12),
      border:       Border.all(color: kRed.withOpacity(0.25)),
    ),
    child: Row(
      children: [
        const Icon(Icons.block_rounded, color: kRed, size: 18),
        const SizedBox(width: 10),
        Text(
          '$count $type محظور${count == 1 ? '' : 'ون'}',
          style: GoogleFonts.cairo(
            color:      kRed,
            fontWeight: FontWeight.w700,
            fontSize:   13,
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// DOCTORS
// ─────────────────────────────────────────────────────────────────────────────
class _BannedDoctorsList extends StatelessWidget {
  final List<DoctorModel> doctors;
  final VoidCallback       onRefresh;
  const _BannedDoctorsList({required this.doctors, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (doctors.isEmpty) {
      return const _EmptyBanned('لا يوجد أطباء محظورون');
    }
    return RefreshIndicator(
      color:     kPurple,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _bannedHeader(doctors.length, 'طبيب'),
          ...doctors.map((d) => _BannedCard(
            name:      d.fullName,
            email:     d.email,
            subtitle:  d.specialization,
            imageUrl:  d.img,
            onUnban: () => confirmAction(
              context:   context,
              title:     'رفع الحظر عن الطبيب',
              message:   'هل تريد رفع الحظر عن ${d.fullName}؟',
              label:     'رفع الحظر',
              color:     kGreen,
              onConfirm: () async {
                final ok = await SuperAdminApi.unBanDoctor(d.id);
                if (!context.mounted) return;
                showResult(context, ok, 'تم رفع الحظر بنجاح', 'فشل رفع الحظر');
                if (ok) onRefresh();
              },
            ),
          )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PATIENTS
// ─────────────────────────────────────────────────────────────────────────────
class _BannedPatientsList extends StatelessWidget {
  final List<PatientModel> patients;
  final VoidCallback        onRefresh;
  const _BannedPatientsList({required this.patients, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (patients.isEmpty) {
      return const _EmptyBanned('لا يوجد مرضى محظورون');
    }
    return RefreshIndicator(
      color:     kPurple,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _bannedHeader(patients.length, 'مريض'),
          ...patients.map((p) => _BannedCard(
            name:     p.fullName,
            email:    p.email,
            subtitle: '${p.governorate ?? ''} - ${p.city ?? ''}',
            imageUrl: p.img,
            onUnban: () => confirmAction(
              context:   context,
              title:     'رفع الحظر عن المريض',
              message:   'هل تريد رفع الحظر عن ${p.fullName}؟',
              label:     'رفع الحظر',
              color:     kGreen,
              onConfirm: () async {
                final ok = await SuperAdminApi.unBanPatient(p.id);
                if (!context.mounted) return;
                showResult(context, ok, 'تم رفع الحظر بنجاح', 'فشل رفع الحظر');
                if (ok) onRefresh();
              },
            ),
          )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NURSES
// ─────────────────────────────────────────────────────────────────────────────
class _BannedNursesList extends StatelessWidget {
  final List<NurseModel> nurses;
  final VoidCallback      onRefresh;
  const _BannedNursesList({required this.nurses, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (nurses.isEmpty) {
      return const _EmptyBanned('لا يوجد ممرضون محظورون');
    }
    return RefreshIndicator(
      color:     kPurple,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _bannedHeader(nurses.length, 'ممرض'),
          ...nurses.map((n) => _BannedCard(
            name:     n.fullName,
            email:    n.email,
            subtitle: 'العمر: ${n.age}',
            imageUrl: n.img,
            onUnban: () => confirmAction(
              context:   context,
              title:     'رفع الحظر عن الممرض',
              message:   'هل تريد رفع الحظر عن ${n.fullName}؟',
              label:     'رفع الحظر',
              color:     kGreen,
              onConfirm: () async {
                final ok = await SuperAdminApi.unBanNurse(n.id);
                if (!context.mounted) return;
                showResult(context, ok, 'تم رفع الحظر بنجاح', 'فشل رفع الحظر');
                if (ok) onRefresh();
              },
            ),
          )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHARMACIES
// ─────────────────────────────────────────────────────────────────────────────
class _BannedPharmaciesList extends StatelessWidget {
  final List<PharmacyModel> pharmacies;
  final VoidCallback         onRefresh;
  const _BannedPharmaciesList({required this.pharmacies, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (pharmacies.isEmpty) {
      return const _EmptyBanned('لا يوجد صيدليات محظورة');
    }
    return RefreshIndicator(
      color:     kPurple,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _bannedHeader(pharmacies.length, 'صيدلية'),
          ...pharmacies.map((p) => _BannedCard(
            name:     p.name,
            email:    '${p.governorate} - ${p.city}',
            subtitle: 'رخصة: ${p.pharmacyLicense ?? "—"}',
            imageUrl: p.realImg,
            onUnban: () => confirmAction(
              context:   context,
              title:     'رفع الحظر عن الصيدلية',
              message:   'هل تريد رفع الحظر عن ${p.name}؟',
              label:     'رفع الحظر',
              color:     kGreen,
              onConfirm: () async {
                final ok = await SuperAdminApi.unBanPharmacy(p.id);
                if (!context.mounted) return;
                showResult(context, ok, 'تم رفع الحظر بنجاح', 'فشل رفع الحظر');
                if (ok) onRefresh();
              },
            ),
          )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BANNED CARD — كارت موحد لكل المحظورين
// ─────────────────────────────────────────────────────────────────────────────
class _BannedCard extends StatelessWidget {
  final String    name, email, subtitle;
  final String?   imageUrl;
  final VoidCallback onUnban;

  const _BannedCard({
    required this.name,
    required this.email,
    required this.subtitle,
    required this.onUnban,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: kRed.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // ── صورة أو حرف ──
            Stack(
              children: [
                CircleAvatar(
                  radius:          24,
                  backgroundColor: kRedLt,
                  backgroundImage:
                      imageUrl != null ? NetworkImage(imageUrl!) : null,
                  child: imageUrl == null
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: GoogleFonts.cairo(
                            color:      kRed,
                            fontWeight: FontWeight.w700,
                            fontSize:   16,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  left:   0,
                  child: Container(
                    width:       14,
                    height:      14,
                    decoration: BoxDecoration(
                      color:  kRed,
                      shape:  BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.block_rounded,
                      color: Colors.white,
                      size:  8,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 12),

            // ── معلومات ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w700,
                      fontSize:   14,
                      color:      const Color(0xFF1E1040),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color:    Colors.grey,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color:    Colors.grey.shade500,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // ── زرار رفع الحظر ──
            GestureDetector(
              onTap: onUnban,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color:        kGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border:       Border.all(color: kGreen.withOpacity(0.35)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_open_rounded,
                        color: kGreen, size: 18),
                    const SizedBox(height: 3),
                    Text(
                      'رفع\nالحظر',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color:      kGreen,
                        fontSize:   10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE مخصص للمحظورين
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyBanned extends StatelessWidget {
  final String message;
  const _EmptyBanned(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding:     const EdgeInsets.all(20),
            decoration:  BoxDecoration(
              color:        kGreenLt,
              shape:        BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              size:  52,
              color: kGreen,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.cairo(
              color:      Colors.grey,
              fontSize:   15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'لا يوجد حسابات محظورة حالياً',
            style: GoogleFonts.cairo(
              color:    Colors.grey.shade400,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}