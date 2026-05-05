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
  late TabController _tab;
  List<Map> _pending   = [];
  List<Map> _confirmed = [];
  bool      _loading   = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await Future.wait([
      SuperAdminApi.getPendingNurses(),
      SuperAdminApi.getConfirmedNurses(),
    ]);
    if (mounted) {
      setState(() {
        _pending   = r[0];
        _confirmed = r[1];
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
            ],
          ),
          const SizedBox(height: 14),
          TabContent(
            controller: _tab,
            children: [
              _NurseList(items: _pending,   isPending: true,  onRefresh: _load),
              _NurseList(items: _confirmed, isPending: false, onRefresh: _load),
            ],
          ),
        ],
      ),
    );
  }
}

class _NurseList extends StatelessWidget {
  final List<Map>    items;
  final bool         isPending;
  final VoidCallback onRefresh;
  const _NurseList(
      {required this.items, required this.isPending, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
          isPending ? 'لا يوجد ممرضون معلقون' : 'لا يوجد ممرضون مقبولون');
    }
    return Column(
      children: items.map((n) => PersonCard(
        id:         n['id'],
        name:       n['fullName'] ?? '',
        email:      n['email'] ?? '',
        subtitle:   'العمر: ${n['age']}',
        badge:      isPending ? 'معلق' : 'مقبول',
        badgeColor: isPending ? kAmber : kGreen,
        actions: isPending
            ? [
                ActionButton(
                  label: 'قبول',
                  color: kGreen,
                  icon:  Icons.check_circle_outline_rounded,
                  onTap: () async {
                    final ok =
                        await SuperAdminApi.changeStatus(n['id'], 'Accepted');
                    showResult(context, ok, 'تم قبول الممرض', 'فشل القبول');
                    if (ok) onRefresh();
                  },
                ),
                ActionButton(
                  label: 'رفض',
                  color: kRed,
                  icon:  Icons.cancel_outlined,
                  onTap: () async {
                    final ok =
                        await SuperAdminApi.changeStatus(n['id'], 'Rejected');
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
              ]
            : [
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