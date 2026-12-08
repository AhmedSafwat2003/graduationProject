// lib/features/super_admin/dashboard/super_admin_nurses_tab.dart
// ─── Tab 2: Nurses ───────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class NursesTab extends StatefulWidget {
  const NursesTab({super.key});

  @override
  State<NursesTab> createState() => _NursesTabState();
}

class _NursesTabState extends State<NursesTab>
    with SingleTickerProviderStateMixin {
  late TabController  _tab;
  List<Map>           _pending   = [];
  List<Map>           _confirmed = [];
  List<NurseModel>    _all       = [];
  bool                _loading   = true;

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
      SuperAdminApi.getPendingNurses(),
      SuperAdminApi.getConfirmedNurses(),
      SuperAdminApi.getAllNurses(),
    ]);
    if (mounted) {
      setState(() {
        _pending   = r[0] as List<Map>;
        _confirmed = r[1] as List<Map>;
        _all       = r[2] as List<NurseModel>;
        _loading   = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AppLoader();
    return PageScroll(
      title:     'إدارة الممرضين',
      subtitle:  'مراجعة وإدارة جميع الممرضين',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTabBar(
            controller: _tab,
            color:      kGreen,
            tabs: [
              'معلق (${_pending.length})',
              'مقبول (${_confirmed.length})',
              'الكل (${_all.length})',
            ],
          ),
          const SizedBox(height: 14),
          TabContent(
            controller: _tab,
            children: [
              _NursePendingList(items: _pending,   onRefresh: _load),
              _NurseConfirmedList(items: _confirmed),
              _AllNursesList(nurses: _all,         onRefresh: _load),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة الممرضين المعلقين — قبول / رفض
// ─────────────────────────────────────────────────────────────────────────────
class _NursePendingList extends StatelessWidget {
  final List<Map>    items;
  final VoidCallback onRefresh;
  const _NursePendingList({required this.items, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState('لا يوجد ممرضون معلقون');
    return Column(
      children: items.map((n) => PersonCard(
        id:         n['id'],
        name:       n['fullName'] ?? '',
        email:      n['email']   ?? '',
        subtitle:   'العمر: ${n['age']}',
        badge:      'معلق',
        badgeColor: kAmber,
        actions: [
          ActionButton(
            label: 'قبول',
            color: kGreen,
            icon:  Icons.check_circle_outline_rounded,
            onTap: () async {
              final ok = await SuperAdminApi.changeStatus(n['id'], 'Accepted');
              if (!context.mounted) return;
              showResult(context, ok, 'تم قبول الممرض', 'فشل القبول');
              if (ok) onRefresh();
            },
          ),
          ActionButton(
            label: 'رفض',
            color: kRed,
            icon:  Icons.cancel_outlined,
            onTap: () async {
              final ok = await SuperAdminApi.changeStatus(n['id'], 'Rejected');
              if (!context.mounted) return;
              showResult(context, ok, 'تم رفض الممرض', 'فشل الرفض');
              if (ok) onRefresh();
            },
          ),
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showNurseDetails(context, n['id']),
          ),
        ],
      )).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة الممرضين المقبولين
// ─────────────────────────────────────────────────────────────────────────────
class _NurseConfirmedList extends StatelessWidget {
  final List<Map> items;
  const _NurseConfirmedList({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState('لا يوجد ممرضون مقبولون');
    return Column(
      children: items.map((n) => PersonCard(
        id:         n['id'],
        name:       n['fullName'] ?? '',
        email:      n['email']   ?? '',
        subtitle:   'العمر: ${n['age']}',
        badge:      'مقبول',
        badgeColor: kGreen,
        actions: [
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showNurseDetails(context, n['id']),
          ),
        ],
      )).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة كل الممرضين — حظر / رفع حظر
// ─────────────────────────────────────────────────────────────────────────────
class _AllNursesList extends StatelessWidget {
  final List<NurseModel> nurses;
  final VoidCallback      onRefresh;
  const _AllNursesList({required this.nurses, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (nurses.isEmpty) return const EmptyState('لا يوجد ممرضون');
    return Column(
      children: nurses.map((n) => PersonCard(
        id:         n.id,
        name:       n.fullName,
        email:      n.email,
        subtitle:   'العمر: ${n.age}',
        imageUrl:   n.img,
        badge:      n.isBanned ? 'محظور' : null,
        badgeColor: n.isBanned ? kRed : kGreen,
        actions: [
          if (n.isBanned)
            ActionButton(
              label: 'رفع الحظر',
              color: kGreen,
              icon:  Icons.lock_open_rounded,
              onTap: () => confirmAction(
                context:   context,
                title:     'رفع الحظر',
                message:   'هل تريد رفع الحظر عن هذا الممرض؟',
                label:     'رفع الحظر',
                color:     kGreen,
                onConfirm: () async {
                  final ok = await SuperAdminApi.unBanNurse(n.id);
                  if (!context.mounted) return;
                  showResult(context, ok, 'تم رفع الحظر', 'فشل رفع الحظر');
                  if (ok) onRefresh();
                },
              ),
            )
          else
            ActionButton(
              label: 'حظر',
              color: kAmber,
              icon:  Icons.block_rounded,
              onTap: () => confirmAction(
                context:   context,
                title:     'حظر الممرض',
                message:   'هل تريد حظر هذا الممرض؟ سيتم حذف حسابه ولن يتمكن من الدخول.',
                label:     'حظر',
                color:     kAmber,
                onConfirm: () async {
                  final ok = await SuperAdminApi.banNurse(n.id);
                  if (!context.mounted) return;
                  showResult(context, ok, 'تم حظر الممرض وحذفه', 'فشل الحظر');
                  if (ok) onRefresh();
                },
              ),
            ),
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showNurseDetails(context, n.id),
          ),
        ],
      )).toList(),
    );
  }
}