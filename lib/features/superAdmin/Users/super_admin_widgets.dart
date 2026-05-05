// lib/features/super_admin/dashboard/super_admin_widgets.dart
// ─── Shared Reusable Widgets ─────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'super_admin_core.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PAGE SCROLL WRAPPER
// ─────────────────────────────────────────────────────────────────────────────
class PageScroll extends StatelessWidget {
  final String    title, subtitle;
  final Widget    child;
  final Future<void> Function()? onRefresh;

  const PageScroll({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4, height: 36,
                decoration: BoxDecoration(
                  color: kPurple,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.cairo(
                            fontSize: 20, fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E1040))),
                    Text(subtitle,
                        style: GoogleFonts.cairo(
                            fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          child,
          const SizedBox(height: 30),
        ],
      ),
    );

    if (onRefresh != null) {
      content = RefreshIndicator(
        color:     kPurple,
        onRefresh: onRefresh!,
        child:     content,
      );
    }
    return content;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB BAR
// ─────────────────────────────────────────────────────────────────────────────
class AppTabBar extends StatelessWidget {
  final TabController controller;
  final Color         color;
  final List<String>  tabs;
  final bool          isScrollable;

  const AppTabBar({
    super.key,
    required this.controller,
    required this.color,
    required this.tabs,
    this.isScrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 8, offset: const Offset(0, 2))
        ],
      ),
      child: TabBar(
        controller:           controller,
        isScrollable:         isScrollable,
        labelStyle:           GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12),
        indicatorColor:       color,
        labelColor:           color,
        unselectedLabelColor: Colors.grey,
        tabs:                 tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB CONTENT (animated)
// ─────────────────────────────────────────────────────────────────────────────
class TabContent extends StatelessWidget {
  final TabController   controller;
  final List<Widget>    children;
  const TabContent({super.key, required this.controller, required this.children});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => children[controller.index],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PERSON CARD
// ─────────────────────────────────────────────────────────────────────────────
class PersonCard extends StatelessWidget {
  final String       id, name, email, subtitle;
  final String?      badge, imageUrl;
  final Color        badgeColor;
  final List<Widget> actions;

  const PersonCard({
    super.key,
    required this.id,
    required this.name,
    required this.email,
    required this.subtitle,
    required this.badgeColor,
    required this.actions,
    this.badge,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 10, offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius:          22,
                backgroundColor: kPurpleLt,
                backgroundImage: imageUrl != null ? NetworkImage(imageUrl!) : null,
                child: imageUrl == null
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: GoogleFonts.cairo(
                            color: kPurple, fontWeight: FontWeight.w700))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(name,
                              style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color:        badgeColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(badge!,
                                style: GoogleFonts.cairo(
                                    color: badgeColor, fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(email,
                        style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey),
                        overflow: TextOverflow.ellipsis, maxLines: 1),
                    if (subtitle.isNotEmpty)
                      Text(subtitle,
                          style: GoogleFonts.cairo(
                              fontSize: 11, color: Colors.grey.shade500),
                          overflow: TextOverflow.ellipsis, maxLines: 1),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: actions),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTION CHIP
// ─────────────────────────────────────────────────────────────────────────────
class ActionButton extends StatelessWidget {
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  final IconData?    icon;

  const ActionButton({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:        color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: color, size: 13),
              const SizedBox(width: 4),
            ],
            Text(label,
                style: GoogleFonts.cairo(
                    color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION TITLE
// ─────────────────────────────────────────────────────────────────────────────
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.cairo(
          fontSize: 15, fontWeight: FontWeight.w800,
          color: const Color(0xFF1E1040)));
}

// ─────────────────────────────────────────────────────────────────────────────
// LOADER
// ─────────────────────────────────────────────────────────────────────────────
class AppLoader extends StatelessWidget {
  const AppLoader({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: kPurple));
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final String message;
  const EmptyState(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded, size: 48, color: Colors.grey),
          const SizedBox(height: 8),
          Text(message,
              style: GoogleFonts.cairo(color: Colors.grey, fontSize: 14)),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// ALERT BANNER
// ─────────────────────────────────────────────────────────────────────────────
class AlertBanner extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   message;
  const AlertBanner({super.key, required this.icon, required this.color, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: GoogleFonts.cairo(
                    color: color, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFIRM DIALOG
// ─────────────────────────────────────────────────────────────────────────────
class ConfirmDialog extends StatelessWidget {
  final String title, message, confirmLabel;
  final Color  confirmColor;
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.confirmColor,
  });

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      shape:   RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title:   Text(title, style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
      content: Text(message,
          style: GoogleFonts.cairo(color: Colors.grey.shade700, fontSize: 14)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(confirmLabel,
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// TEXT FIELD
// ─────────────────────────────────────────────────────────────────────────────
class AppField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label, hint;
  final bool   obscure;
  final String? Function(String?)? validator;
  final Widget? suffix;

  const AppField({
    super.key,
    required this.ctrl,
    required this.label,
    required this.hint,
    this.obscure = false,
    this.validator,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: const Color(0xFF1E1040))),
        const SizedBox(height: 6),
        TextFormField(
          controller:  ctrl,
          obscureText: obscure,
          validator:   validator,
          style:       GoogleFonts.cairo(fontSize: 14),
          decoration: InputDecoration(
            hintText:       hint,
            hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 13),
            suffixIcon:     suffix,
            filled:         true,
            fillColor:      const Color(0xFFF5F3FF),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 13),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: kPurple, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: kRed),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   const BorderSide(color: kRed, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DETAILS BOTTOM SHEET
// ─────────────────────────────────────────────────────────────────────────────
class DetailsSheet extends StatelessWidget {
  final Map    data;
  final String type;
  const DetailsSheet({super.key, required this.data, required this.type});

  @override
  Widget build(BuildContext context) {
    final fields = _buildFields();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize:     0.95,
        minChildSize:     0.4,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4,
                decoration: BoxDecoration(
                  color:        Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              if (data['img'] != null || data['realImg'] != null)
                CircleAvatar(
                  radius: 38,
                  backgroundImage:
                      NetworkImage(data['img'] ?? data['realImg']),
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  data['fullName'] ?? data['name'] ?? '',
                  style: GoogleFonts.cairo(
                      fontSize: 17, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(indent: 20, endIndent: 20),
              Expanded(
                child: ListView(
                  controller: ctrl,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  children: [
                    ...fields.map((f) => _DetailRow(label: f.$1, value: f.$2)),
                    if (data['crediateImg'] != null) ...[
                      const SizedBox(height: 14),
                      Text('صورة الهوية',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(data['crediateImg'],
                            height: 160, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox()),
                      ),
                    ],
                    if (data['certificationImg'] != null) ...[
                      const SizedBox(height: 14),
                      Text('صورة الشهادة',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(data['certificationImg'],
                            height: 160, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox()),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<(String, String)> _buildFields() {
    final f = <(String, String)>[];
    void a(String l, dynamic v) {
      if (v != null && v.toString().isNotEmpty) f.add((l, v.toString()));
    }
    a('البريد',          data['email']);
    a('رقم الهاتف',     data['phone']);
    a('الجنس',          data['gender'] == 'male' ? 'ذكر' : 'أنثى');
    a('العمر',          data['age']);
    a('تاريخ الميلاد', data['bd']);
    a('المحافظة',       data['governorate']);
    a('المدينة',        data['city']);
    a('العنوان',        data['address']);
    a('الخبرة',         data['experence'] != null
        ? '${data['experence']} سنوات' : null);
    a('الدرجة العلمية', data['degree']);
    if (type == 'doctor') a('التخصص', data['specialization']);
    a('اسم المستخدم',  data['userName']);
    a('رقم الهوية',    data['ssn']);
    return f;
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 13, color: Colors.grey,
                  fontWeight: FontWeight.w500)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E1040))),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER FUNCTIONS
// ─────────────────────────────────────────────────────────────────────────────
void showDoctorDetails(BuildContext ctx, String id) async {
  final d = await SuperAdminApi.getDoctorDetails(id);
  if (d == null || !ctx.mounted) return;
  showModalBottomSheet(
    context: ctx, isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DetailsSheet(data: d, type: 'doctor'),
  );
}

void showNurseDetails(BuildContext ctx, String id) async {
  final d = await SuperAdminApi.getNurseDetails(id);
  if (d == null || !ctx.mounted) return;
  showModalBottomSheet(
    context: ctx, isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DetailsSheet(data: d, type: 'nurse'),
  );
}

void showPharmacyDetails(BuildContext ctx, String id) async {
  final d = await SuperAdminApi.getPharmacyDetails(id);
  if (d == null || !ctx.mounted) return;
  showModalBottomSheet(
    context: ctx, isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DetailsSheet(data: d, type: 'pharmacy'),
  );
}

void showResult(BuildContext ctx, bool ok, String s, String f) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    content: Text(ok ? s : f, style: GoogleFonts.cairo()),
    backgroundColor: ok ? kGreen : kRed,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  ));
}

Future<void> confirmAction({
  required BuildContext context,
  required String       title,
  required String       message,
  required String       label,
  required Color        color,
  required Future<void> Function() onConfirm,
}) async {
  final c = await showDialog<bool>(
    context: context,
    builder: (_) => ConfirmDialog(
        title: title, message: message,
        confirmLabel: label, confirmColor: color),
  );
  if (c == true) await onConfirm();
}