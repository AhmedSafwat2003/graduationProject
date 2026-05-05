// lib/features/doctor/create_prescription_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';

// ══════════════════════════════════════════════════════════════════
// PATIENT INFO  (passed from appointments screen)
// ══════════════════════════════════════════════════════════════════

class PatientInfo {
  final String id;
  final String name;
  final String initial;
  final int    age;
  final String appointmentDate;

  const PatientInfo({
    required this.id,
    required this.name,
    required this.initial,
    required this.age,
    required this.appointmentDate,
  });
}

// ══════════════════════════════════════════════════════════════════
// CREATE PRESCRIPTION SCREEN
// POST /api/Doctor/CreatePrescription
// ══════════════════════════════════════════════════════════════════

class CreatePrescriptionScreen extends StatefulWidget {
  final String      appointmentId;
  final PatientInfo patient;

  const CreatePrescriptionScreen({
    Key? key,
    required this.appointmentId,
    required this.patient,
  }) : super(key: key);

  @override
  State<CreatePrescriptionScreen> createState() =>
      _CreatePrescriptionScreenState();
}

class _CreatePrescriptionScreenState extends State<CreatePrescriptionScreen>
    with SingleTickerProviderStateMixin {

  static const Color _p  = Color(0xFF0165FB);
  static const Color _pd = Color(0xFF0047C3);

  final _diagnosisCtrl = TextEditingController();
  final List<_MedicineEntry> _medicines = [_MedicineEntry()];

  bool _saving = false;

  late AnimationController _anim;
  late Animation<double>   _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _anim.forward();
  }

  @override
  void dispose() {
    _diagnosisCtrl.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _addMedicine() => setState(() => _medicines.add(_MedicineEntry()));
  void _removeMedicine(int i) {
    if (_medicines.length == 1) return;
    setState(() => _medicines.removeAt(i));
  }

  Future<void> _submit() async {
    final diagnosis = _diagnosisCtrl.text.trim();
    if (diagnosis.isEmpty) { _snack('يرجى إدخال التشخيص', err: true); return; }

    final meds = _medicines
        .where((m) => m.nameCtrl.text.trim().isNotEmpty)
        .map((m) => {'name': m.nameCtrl.text.trim(), 'dosage': m.dosageCtrl.text.trim()})
        .toList();

    if (meds.isEmpty) { _snack('يرجى إضافة دواء واحد على الأقل', err: true); return; }

    setState(() => _saving = true);

    final result = await MedixApiService.createPrescription(
      appointmentId: widget.appointmentId,
      patientId:     widget.patient.id,
      diagnosis:     diagnosis,
      medicines:     meds,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _showSuccess();
    } else {
      _snack(result['message'] ?? 'حدث خطأ', err: true);
    }
  }

  void _showSuccess() {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 28),
            Container(
              width: 86, height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF10B981)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(color: Colors.green.withOpacity(.35),
                    blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 46),
            ),
            const SizedBox(height: 18),
            Text('تم إرسال الروشتة! ✅',
                style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(widget.patient.name,
                style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[600])),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _p,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('رائع! — العودة للمواعيد',
                    style: GoogleFonts.cairo(fontSize: 16,
                        fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _snack(String msg, {bool err = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(err ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(msg, style: GoogleFonts.cairo(color: Colors.white))),
        ]),
        backgroundColor: err ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFF3F6FF),
      appBar: AppBar(
        backgroundColor: _p,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('كتابة روشتة', style: GoogleFonts.cairo(
            fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _fade,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
          child: Column(children: [

            // ── Patient Card ─────────────────────────────
            _patientCard(),
            const SizedBox(height: 20),

            // ── Diagnosis ────────────────────────────────
            _sectionCard(
              title: 'التشخيص',
              icon:  Icons.medical_information_outlined,
              child: TextField(
                controller:  _diagnosisCtrl,
                maxLines:    4,
                textAlign:   TextAlign.right,
                style:       GoogleFonts.cairo(fontSize: 14),
                decoration: InputDecoration(
                  hintText:  'اكتب التشخيص بالتفصيل...',
                  hintStyle: GoogleFonts.cairo(
                      color: Colors.grey[400], fontSize: 13),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                  filled:    true,
                  fillColor: const Color(0xFFF5F8FF),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Medicines ─────────────────────────────────
            _sectionCard(
              title: 'الأدوية',
              icon:  Icons.medication_rounded,
              trailing: TextButton.icon(
                onPressed: _addMedicine,
                icon:  const Icon(Icons.add_rounded, size: 16, color: _p),
                label: Text('إضافة دواء',
                    style: GoogleFonts.cairo(fontSize: 13, color: _p)),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
              ),
              child: Column(children: List.generate(_medicines.length, (i) =>
                  _MedicineCard(
                    key:      ValueKey(i),
                    entry:    _medicines[i],
                    index:    i + 1,
                    canDelete: _medicines.length > 1,
                    onDelete: () => _removeMedicine(i),
                  ),
              )),
            ),
            const SizedBox(height: 28),

            // ── Submit ────────────────────────────────────
            SizedBox(
              width: double.infinity, height: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [_pd, _p, Color(0xFF4D9FFF)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: _p.withOpacity(.38),
                      blurRadius: 18, offset: const Offset(0, 7))],
                ),
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor:     Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _saving
                      ? const SizedBox(width: 26, height: 26,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : Row(mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.send_rounded,
                                color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Text('إرسال الروشتة',
                                style: GoogleFonts.cairo(fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                          ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    ),
  );

  Widget _patientCard() {
    final colors = [
      const Color(0xFF6366F1), const Color(0xFFF59E0B),
      const Color(0xFF10B981), const Color(0xFFEC4899),
      const Color(0xFF8B5CF6), _p,
    ];
    final c = colors[widget.patient.name.hashCode.abs() % colors.length];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [_p.withOpacity(.06), Colors.blue.shade50],
            begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _p.withOpacity(.12)),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
            children: [
          Text(widget.patient.name,
              style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 4),
          Text(widget.patient.appointmentDate,
              style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600])),
        ])),
        const SizedBox(width: 14),
        Container(
          width: 50, height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [c, c.withOpacity(.7)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Center(child: Text(widget.patient.initial,
              style: GoogleFonts.cairo(fontSize: 20,
                  fontWeight: FontWeight.bold, color: Colors.white))),
        ),
      ]),
    );
  }

  Widget _sectionCard({
    required String   title,
    required IconData icon,
    required Widget   child,
    Widget?           trailing,
  }) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white, borderRadius: BorderRadius.circular(18),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05),
          blurRadius: 14, offset: const Offset(0, 3))],
    ),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        trailing ?? const SizedBox.shrink(),
        Row(children: [
          Text(title, style: GoogleFonts.cairo(
              fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_pd, _p]),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
        ]),
      ]),
      Divider(color: Colors.grey.shade100, height: 18, thickness: 1.2),
      child,
    ]),
  );
}

// ══════════════════════════════════════════════════════════════════
// MEDICINE ENTRY (mutable state per medicine row)
// ══════════════════════════════════════════════════════════════════

class _MedicineEntry {
  final nameCtrl   = TextEditingController();
  final dosageCtrl = TextEditingController();
}

class _MedicineCard extends StatelessWidget {
  final _MedicineEntry entry;
  final int            index;
  final bool           canDelete;
  final VoidCallback   onDelete;

  const _MedicineCard({
    Key? key,
    required this.entry,
    required this.index,
    required this.canDelete,
    required this.onDelete,
  }) : super(key: key);

  static const Color _p = Color(0xFF0165FB);

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F8FF),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _p.withOpacity(.15), width: 1.5),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        if (canDelete)
          GestureDetector(
            onTap: onDelete,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                  color: Colors.red.shade50, shape: BoxShape.circle),
              child: Icon(Icons.close_rounded,
                  size: 14, color: Colors.red.shade600),
            ),
          )
        else
          const SizedBox.shrink(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
              color: _p.withOpacity(.1),
              borderRadius: BorderRadius.circular(20)),
          child: Text('دواء $index',
              style: GoogleFonts.cairo(
                  fontSize: 12, fontWeight: FontWeight.bold, color: _p)),
        ),
      ]),
      const SizedBox(height: 10),
      // Drug name
      _field(
        controller: entry.nameCtrl,
        hint:       'اسم الدواء (مثال: Paracetamol)',
        icon:       Icons.medication_rounded,
      ),
      const SizedBox(height: 10),
      // Dosage
      _field(
        controller: entry.dosageCtrl,
        hint:       'الجرعة (مثال: مرتين يومياً لمدة 5 أيام)',
        icon:       Icons.format_list_numbered_rounded,
        maxLines:   2,
      ),
    ]),
  );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) => TextField(
    controller: controller,
    maxLines:   maxLines,
    textAlign:  TextAlign.right,
    style:      GoogleFonts.cairo(fontSize: 13),
    decoration: InputDecoration(
      hintText:  hint,
      hintStyle: GoogleFonts.cairo(color: Colors.grey[400], fontSize: 12),
      prefixIcon: Icon(icon, size: 16, color: _p),
      filled:    true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: _p.withOpacity(.15), width: 1.5)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _p, width: 2)),
    ),
  );
}