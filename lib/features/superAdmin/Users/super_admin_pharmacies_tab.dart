// lib/features/super_admin/dashboard/super_admin_pharmacies_tab.dart
// ─── Tab 3: Pharmacies ───────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class PharmaciesTab extends StatefulWidget {
  const PharmaciesTab({super.key});

  @override
  State<PharmaciesTab> createState() => _PharmaciesTabState();
}

class _PharmaciesTabState extends State<PharmaciesTab>
    with SingleTickerProviderStateMixin {
  late TabController  _tab;
  List<PharmacyModel> _all      = [];
  List<Map>           _pending  = [];
  List<Map>           _approved = [];
  List<Map>           _rejected = [];
  bool                _loading  = true;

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
      SuperAdminApi.getAllPharmacies(),
      SuperAdminApi.getPharmaciesByStatus('Pending'),
      SuperAdminApi.getPharmaciesByStatus('Approved'),
      SuperAdminApi.getPharmaciesByStatus('Rejected'),
    ]);
    if (mounted) {
      setState(() {
        _all      = r[0] as List<PharmacyModel>;
        _pending  = r[1] as List<Map>;
        _approved = r[2] as List<Map>;
        _rejected = r[3] as List<Map>;
        _loading  = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AppLoader();
    return PageScroll(
      title:     'إدارة الصيدليات',
      subtitle:  'مراجعة وإدارة جميع الصيدليات',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTabBar(
            controller:   _tab,
            color:        kAmber,
            isScrollable: true,
            tabs: [
              'الكل (${_all.length})',
              'معلق (${_pending.length})',
              'مقبول (${_approved.length})',
              'مرفوض (${_rejected.length})',
            ],
          ),
          const SizedBox(height: 14),
          TabContent(
            controller: _tab,
            children: [
              _AllPharmaciesList(pharmacies: _all,      onRefresh: _load),
              _PharmacyStatusList(items: _pending,  status: 'Pending',  onRefresh: _load),
              _PharmacyStatusList(items: _approved, status: 'Approved', onRefresh: _load),
              _PharmacyStatusList(items: _rejected, status: 'Rejected', onRefresh: _load),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة كل الصيدليات — حظر / رفع حظر / حذف
// ─────────────────────────────────────────────────────────────────────────────
class _AllPharmaciesList extends StatelessWidget {
  final List<PharmacyModel> pharmacies;
  final VoidCallback        onRefresh;
  const _AllPharmaciesList({required this.pharmacies, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (pharmacies.isEmpty) return const EmptyState('لا يوجد صيدليات');
    return Column(
      children: pharmacies.map((p) => PersonCard(
        id:         p.id,
        name:       p.name,
        email:      '${p.governorate} - ${p.city}',
        subtitle:   'رخصة: ${p.pharmacyLicense ?? "—"}',
        imageUrl:   p.realImg,
        badge:      p.isBanned
            ? 'محظور'
            : p.status,
        badgeColor: p.isBanned
            ? kRed
            : (p.status == 'Approved' ? kGreen : kAmber),
        actions: [
          // ── حظر / رفع حظر ──
          if (p.isBanned)
            ActionButton(
              label: 'رفع الحظر',
              color: kGreen,
              icon:  Icons.lock_open_rounded,
              onTap: () => confirmAction(
                context:   context,
                title:     'رفع الحظر',
                message:   'هل تريد رفع الحظر عن هذه الصيدلية؟',
                label:     'رفع الحظر',
                color:     kGreen,
                onConfirm: () async {
                  final ok = await SuperAdminApi.unBanPharmacy(p.id);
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
                title:     'حظر الصيدلية',
                message:   'هل تريد حظر هذه الصيدلية؟ سيتم حذف حسابها ولن تتمكن من الدخول.',
                label:     'حظر',
                color:     kAmber,
                onConfirm: () async {
                  final ok = await SuperAdminApi.banPharmacy(p.id);
                  if (!context.mounted) return;
                  showResult(context, ok, 'تم حظر الصيدلية وحذفها', 'فشل الحظر');
                  if (ok) onRefresh();
                },
              ),
            ),
          // ── حذف نهائي ──
          ActionButton(
            label: 'حذف',
            color: kRed,
            icon:  Icons.delete_outline_rounded,
            onTap: () => confirmAction(
              context:   context,
              title:     'حذف الصيدلية',
              message:   'سيتم حذف الصيدلية نهائياً.',
              label:     'حذف',
              color:     kRed,
              onConfirm: () async {
                final ok = await SuperAdminApi.deletePharmacy(p.id);
                if (!context.mounted) return;
                showResult(context, ok, 'تم الحذف', 'فشل الحذف');
                if (ok) onRefresh();
              },
            ),
          ),
        ],
      )).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// قائمة الصيدليات حسب الحالة — قبول / رفض / تفاصيل
// ─────────────────────────────────────────────────────────────────────────────
class _PharmacyStatusList extends StatelessWidget {
  final List<Map>    items;
  final String       status;
  final VoidCallback onRefresh;
  const _PharmacyStatusList(
      {required this.items, required this.status, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState('لا يوجد صيدليات');
    return Column(
      children: items.map((p) => PersonCard(
        id:         p['id'],
        name:       p['name'] ?? '',
        email:      '${p['governorate']} - ${p['city']}',
        subtitle:   '',
        imageUrl:   p['realImg'],
        badge:      status,
        badgeColor: status == 'Approved'
            ? kGreen
            : status == 'Pending'
                ? kAmber
                : kRed,
        actions: [
          if (status == 'Pending') ...[
            ActionButton(
              label: 'قبول',
              color: kGreen,
              icon:  Icons.check_circle_outline_rounded,
              onTap: () async {
                final ok = await SuperAdminApi.changeStatus(p['id'], 'Accepted');
                if (!context.mounted) return;
                showResult(context, ok, 'تمت الموافقة', 'فشل القبول');
                if (ok) onRefresh();
              },
            ),
            ActionButton(
              label: 'رفض',
              color: kRed,
              icon:  Icons.cancel_outlined,
              onTap: () async {
                final ok = await SuperAdminApi.changeStatus(p['id'], 'Rejected');
                if (!context.mounted) return;
                showResult(context, ok, 'تم الرفض', 'فشل الرفض');
                if (ok) onRefresh();
              },
            ),
          ],
          ActionButton(
            label: 'تفاصيل',
            color: kBlue,
            icon:  Icons.info_outline_rounded,
            onTap: () => showPharmacyDetails(context, p['id']),
          ),
        ],
      )).toList(),
    );
  }
}