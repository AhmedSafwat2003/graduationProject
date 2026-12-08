// lib/features/super_admin/dashboard/super_admin_patients_tab.dart
// ─── Tab 4: Patients ─────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'super_admin_core.dart';
import 'super_admin_widgets.dart';

class PatientsTab extends StatefulWidget {
  const PatientsTab({super.key});

  @override
  State<PatientsTab> createState() => _PatientsTabState();
}

class _PatientsTabState extends State<PatientsTab> {
  List<PatientModel> _patients = [];
  bool               _loading  = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final p = await SuperAdminApi.getAllPatients();
    if (mounted) setState(() { _patients = p; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AppLoader();
    return PageScroll(
      title:     'إدارة المرضى',
      subtitle:  'قائمة جميع المرضى المسجلين',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('المرضى (${_patients.length})'),
          const SizedBox(height: 10),
          ..._patients.map((p) => PersonCard(
            id:         p.id,
            name:       p.fullName,
            email:      p.email,
            subtitle:   '${p.governorate ?? ''} - ${p.city ?? ''}',
            imageUrl:   p.img,
            badge:      p.isBanned
                ? 'محظور'
                : (p.gender == 'male' ? 'ذكر' : 'أنثى'),
            badgeColor: p.isBanned
                ? kRed
                : (p.gender == 'male' ? kBlue : kPurple),
            actions: [
              // ── لو محظور: اعرض زرار رفع الحظر ──
              if (p.isBanned)
                ActionButton(
                  label: 'رفع الحظر',
                  color: kGreen,
                  icon:  Icons.lock_open_rounded,
                  onTap: () => confirmAction(
                    context:   context,
                    title:     'رفع الحظر',
                    message:   'هل تريد رفع الحظر عن هذا المريض؟',
                    label:     'رفع الحظر',
                    color:     kGreen,
                    onConfirm: () async {
                      final ok = await SuperAdminApi.unBanPatient(p.id);
                      if (!context.mounted) return;
                      showResult(context, ok, 'تم رفع الحظر', 'فشل رفع الحظر');
                      if (ok) _load();
                    },
                  ),
                )
              // ── لو مش محظور: اعرض زرار الحظر ──
              else
                ActionButton(
                  label: 'حظر',
                  color: kRed,
                  icon:  Icons.block_rounded,
                  onTap: () => confirmAction(
                    context:   context,
                    title:     'حظر المريض',
                    message:   'هل تريد حظر هذا المريض؟ سيتم حذف حسابه ولن يتمكن من الدخول.',
                    label:     'حظر',
                    color:     kRed,
                    onConfirm: () async {
                      final ok = await SuperAdminApi.banPatient(p.id);
                      if (!context.mounted) return;
                      showResult(context, ok, 'تم حظر المريض وحذفه', 'فشل الحظر');
                      if (ok) _load();
                    },
                  ),
                ),
            ],
          )),
        ],
      ),
    );
  }
}