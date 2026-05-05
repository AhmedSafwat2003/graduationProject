// lib/features/super_admin/dashboard/super_admin_doctors_tab.dart
// ─── Tab 1: Doctors ──────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class DoctorsTab extends StatefulWidget {
  const DoctorsTab({super.key});

  @override
  State<DoctorsTab> createState() => _DoctorsTabState();
}

class _DoctorsTabState extends State<DoctorsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<Map>         _pending   = [];
  List<Map>         _confirmed = [];
  List<DoctorModel> _all       = [];
  bool              _loading   = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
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
      SuperAdminApi.getPendingDoctors(),
      SuperAdminApi.getConfirmedDoctors(),
      SuperAdminApi.getAllDoctors(),
    ]);
    if (mounted) {
      setState(() {
        _pending   = r[0] as List<Map>;
        _confirmed = r[1] as List<Map>;
        _all       = r[2] as List<DoctorModel>;
        _loading   = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AppLoader();
    return PageScroll(
      title:     'إدارة الأطباء',
      subtitle:  'مراجعة وإدارة جميع الأطباء',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTabBar(
            controller: _tab,
            color:      kPurple,
            tabs: [
              'معلق (${_pending.length})',
              'مقبول (${_confirmed.length})',
              'الكل (${_all.length})',
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 200),
            child: TabContent(
              controller: _tab,
              children: [
                _PendingDoctorsList(items: _pending,   onRefresh: _load),
                _ConfirmedDoctorsList(items: _confirmed),
                _AllDoctorsList(doctors: _all,         onRefresh: _load),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة الأطباء المعلقين — قبول / رفض
// ─────────────────────────────────────────────────────────────────────────────
class _PendingDoctorsList extends StatelessWidget {
  final List<Map>    items;
  final VoidCallback onRefresh;
  const _PendingDoctorsList({required this.items, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState('لا يوجد أطباء معلقون');
    return Column(
      children: items.map((d) => PersonCard(
        id:         d['id'],
        name:       d['fullName'] ?? '',
        email:      d['email']   ?? '',
        subtitle:   d['specialization'] ?? '',
        badge:      'معلق',
        badgeColor: kAmber,
        actions: [
          ActionButton(
            label: 'قبول',
            color: kGreen,
            icon:  Icons.check_circle_outline_rounded,
            onTap: () async {
              final ok = await SuperAdminApi.changeStatus(d['id'], 'Accepted');
              if (!context.mounted) return;
              showResult(context, ok, 'تم قبول الطبيب', 'فشل القبول');
              if (ok) onRefresh();
            },
          ),
          ActionButton(
            label: 'رفض',
            color: kRed,
            icon:  Icons.cancel_outlined,
            onTap: () async {
              final ok = await SuperAdminApi.changeStatus(d['id'], 'Rejected');
              if (!context.mounted) return;
              showResult(context, ok, 'تم رفض الطبيب', 'فشل الرفض');
              if (ok) onRefresh();
            },
          ),
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showDoctorDetails(context, d['id']),
          ),
        ],
      )).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة الأطباء المقبولين
// ─────────────────────────────────────────────────────────────────────────────
class _ConfirmedDoctorsList extends StatelessWidget {
  final List<Map> items;
  const _ConfirmedDoctorsList({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState('لا يوجد أطباء مقبولون');
    return Column(
      children: items.map((d) => PersonCard(
        id:         d['id'],
        name:       d['fullName'] ?? '',
        email:      d['email']   ?? '',
        subtitle:   d['specialization'] ?? '',
        badge:      'مقبول',
        badgeColor: kGreen,
        actions: [
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showDoctorDetails(context, d['id']),
          ),
        ],
      )).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة كل الأطباء — حظر / رفع حظر / حذف
// ─────────────────────────────────────────────────────────────────────────────
class _AllDoctorsList extends StatelessWidget {
  final List<DoctorModel> doctors;
  final VoidCallback       onRefresh;
  const _AllDoctorsList({required this.doctors, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (doctors.isEmpty) return const EmptyState('لا يوجد أطباء');
    return Column(
      children: doctors.map((d) => PersonCard(
        id:         d.id,
        name:       d.fullName,
        email:      d.email,
        subtitle:   d.specialization,
        imageUrl:   d.img,
        badge:      d.isBanned ? 'محظور' : null,
        badgeColor: d.isBanned ? kRed : kPurple,
        actions: [
          // ── لو محظور: اعرض زرار رفع الحظر ──
          if (d.isBanned)
            ActionButton(
              label: 'رفع الحظر',
              color: kGreen,
              icon:  Icons.lock_open_rounded,
              onTap: () => confirmAction(
                context:   context,
                title:     'رفع الحظر',
                message:   'هل تريد رفع الحظر عن هذا الطبيب؟',
                label:     'رفع الحظر',
                color:     kGreen,
                onConfirm: () async {
                  final ok = await SuperAdminApi.unBanDoctor(d.id);
                  if (!context.mounted) return;
                  showResult(context, ok, 'تم رفع الحظر', 'فشل رفع الحظر');
                  if (ok) onRefresh();
                },
              ),
            )
          // ── لو مش محظور: اعرض زرار الحظر ──
          else
            ActionButton(
              label: 'حظر',
              color: kAmber,
              icon:  Icons.block_rounded,
              onTap: () => confirmAction(
                context:   context,
                title:     'حظر الطبيب',
                message:   'هل تريد حظر هذا الطبيب؟ سيتم حذف حسابه ولن يتمكن من الدخول.',
                label:     'حظر',
                color:     kAmber,
                onConfirm: () async {
                  final ok = await SuperAdminApi.banDoctor(d.id);
                  if (!context.mounted) return;
                  showResult(context, ok, 'تم حظر الطبيب وحذفه', 'فشل الحظر');
                  if (ok) onRefresh();
                },
              ),
            ),
          // ── زرار التفاصيل دايماً ظاهر ──
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showDoctorDetails(context, d.id),
          ),
        ],
      )).toList(),
    );
  }
}