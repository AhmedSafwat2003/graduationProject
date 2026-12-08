// lib/features/patient/pharmacy_finder/my_prescriptions_page.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'patient_pharmacy_api_service.dart';

class MyPrescriptionsPage extends StatefulWidget {
  final String patientId;
  const MyPrescriptionsPage({super.key, required this.patientId});

  @override
  State<MyPrescriptionsPage> createState() => _MyPrescriptionsPageState();
}

class _MyPrescriptionsPageState extends State<MyPrescriptionsPage> {
  static const Color _primary = Color(0xFF0165FB);

  List<Map<String, dynamic>> _all     = [];
  bool   _loading = true;
  String _filter  = 'all';

  // ✅ تحديث تلقائي كل 15 ثانية
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  // ✅ silent=true = تحديث في الخلفية بدون loading indicator
  Future<void> _load({bool silent = false}) async {
    if (!mounted) return;
    if (!silent) setState(() => _loading = true);
    final data = await PatientPharmacyApiService.getPatientPrescriptions(
        patientId: widget.patientId);
    if (mounted) {
      setState(() {
        _all     = data;
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filter == 'all') return _all;
    return _all.where((p) => p['status'] == _filter).toList();
  }

  static const _knownPharmacies = [
    {'id': '233a5ec5-a2a0-45e4-8e25-cccf317993b8', 'name': 'Tamer'},
    {'id': '52b305b3-57e2-4bee-9738-978867f25264', 'name': 'الريحانه'},
    {'id': 'b08f78b5-2f5c-46da-a978-41e0e5a163d7', 'name': 'حازم'},
    {'id': '999be13f-8db4-422b-b2f8-f403a67a3dc0', 'name': 'السود'},
    {'id': '0639ce6c-d3b1-4e84-910f-651d9595973a', 'name': 'lamine'},
  ];

  Future<void> _showUploadSheet() async {
    final notesCtrl = TextEditingController();
    File?  image;
    String selId   = '';
    String selName = '';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left:   16,
            right:  16,
            top:    20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize:     MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('رفع روشتة جديدة',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                        fontSize:   17,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText:  'اختر الصيدلية',
                    labelStyle: GoogleFonts.cairo(color: Colors.grey),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: _knownPharmacies
                      .map((p) => DropdownMenuItem(
                            value: p['id'],
                            child: Text(p['name']!,
                                style: GoogleFonts.cairo(fontSize: 14)),
                          ))
                      .toList(),
                  onChanged: (v) => setS(() {
                    selId   = v ?? '';
                    selName = _knownPharmacies.firstWhere(
                        (p) => p['id'] == v,
                        orElse: () => {'name': ''})['name']!;
                  }),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () async {
                    final p = await ImagePicker().pickImage(
                        source:       ImageSource.gallery,
                        imageQuality: 80);
                    if (p != null) setS(() => image = File(p.path));
                  },
                  child: Container(
                    height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: image != null
                              ? _primary
                              : Colors.grey.shade300,
                          width: image != null ? 2 : 1),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade50,
                    ),
                    child: image != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(image!, fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size:  40,
                                  color: Colors.grey),
                              const SizedBox(height: 6),
                              Text('اضغط لاختيار صورة الروشتة',
                                  style: GoogleFonts.cairo(
                                      color:    Colors.grey,
                                      fontSize: 13)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller:    notesCtrl,
                  maxLines:      2,
                  decoration: InputDecoration(
                    hintText:  'ملاحظات للصيدلاني (اختياري)',
                    hintStyle: GoogleFonts.cairo(color: Colors.grey),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  style: GoogleFonts.cairo(),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: (image == null || selId.isEmpty)
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          final res = await PatientPharmacyApiService
                              .sendPrescription(
                            pharmacyId:      selId,
                            patientId:       widget.patientId,
                            prescriptionImg: image!,
                            notes: notesCtrl.text.trim(),
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(
                            content: Text(
                              res['success'] == true
                                  ? '✅ تم إرسال الروشتة بنجاح!'
                                  : '❌ ${res['message']}',
                              style: GoogleFonts.cairo()),
                            backgroundColor: res['success'] == true
                                ? Colors.green
                                : Colors.red,
                          ));
                          if (res['success'] == true) _load();
                        },
                  child: Text('إرسال الروشتة',
                      style: GoogleFonts.cairo(
                          color:      Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize:   15)),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ✅ زر رفع + مؤشر التحديث التلقائي
        GestureDetector(
          onTap: _showUploadSheet,
          child: Container(
            margin:  const EdgeInsets.fromLTRB(14, 14, 14, 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color:        const Color(0xFFE8F0FE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primary.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.upload_file_outlined,
                    color: _primary, size: 22),
                const SizedBox(width: 8),
                Text('رفع روشتة جديدة',
                    style: GoogleFonts.cairo(
                        color:      _primary,
                        fontWeight: FontWeight.w600,
                        fontSize:   15)),
              ],
            ),
          ),
        ),
        // فلتر
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('الكل',          'all'),
                const SizedBox(width: 8),
                _chip('⏳ في الانتظار', 'Pending'),
                const SizedBox(width: 8),
                _chip('✓ مؤكدة',       'Confirmed'),
              ],
            ),
          ),
        ),
        // القائمة
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: _primary))
              : RefreshIndicator(
                  onRefresh: () => _load(),
                  color: _primary,
                  child: _filtered.isEmpty
                      ? ListView(children: [
                          const SizedBox(height: 60),
                          const Center(
                              child: Icon(
                                  Icons.medical_services_outlined,
                                  size:  52,
                                  color: Colors.grey)),
                          const SizedBox(height: 10),
                          Center(
                            child: Text('لا توجد روشتات',
                                style: GoogleFonts.cairo(
                                    color:    Colors.grey,
                                    fontSize: 15)),
                          ),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount:   _filtered.length,
                          itemBuilder: (_, i) => _card(_filtered[i]),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _chip(String label, String val) {
    final active = _filter == val;
    return GestureDetector(
      onTap: () => setState(() => _filter = val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color:        active ? _primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? _primary : Colors.grey.shade300),
        ),
        child: Text(label,
            style: GoogleFonts.cairo(
                fontSize:   13,
                color: active ? Colors.white : Colors.grey.shade600,
                fontWeight:
                    active ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }

  Widget _card(Map<String, dynamic> p) {
    final isConf    = p['status'] == 'Confirmed';
    final createdAt = DateTime.tryParse(p['createdAt'] ?? '');
    final dateStr   = createdAt != null
        ? DateFormat('dd/MM/yyyy – hh:mm a').format(createdAt)
        : '-';
    final imgUrl     = p['prescriptionImg'] as String?;
    final notes      = p['notes']           as String?;
    final pharmNotes = p['pharmacyNotes']   as String?;
    final validImg   = imgUrl != null &&
        imgUrl.isNotEmpty &&
        !imgUrl.contains('test.com');

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset:     const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(dateStr,
                    style: GoogleFonts.cairo(
                        fontSize: 12,
                        color:    Colors.grey.shade600)),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isConf
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isConf ? '✓ تم التأكيد' : '⏳ في الانتظار',
                    style: GoogleFonts.cairo(
                        fontSize:   12,
                        fontWeight: FontWeight.w600,
                        color: isConf
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFF57F17)),
                  ),
                ),
              ],
            ),
          ),
          if (validImg)
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        _FullPrescImage(url: imgUrl!))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    imgUrl!,
                    height: 110,
                    width:  double.infinity,
                    fit:    BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imgPlaceholder(),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _imgPlaceholder(),
            ),
          if (notes != null && notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.note_outlined,
                      size: 15, color: Colors.grey),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(notes,
                        style: GoogleFonts.cairo(
                            fontSize: 13,
                            color:    Colors.grey.shade700)),
                  ),
                ],
              ),
            ),
          if (pharmNotes != null && pharmNotes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.local_pharmacy_outlined,
                      size: 15, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text('رد الصيدلية: $pharmNotes',
                        style: GoogleFonts.cairo(
                            fontSize:   13,
                            color:      const Color(0xFF2E7D32),
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        height: 90,
        width:  double.infinity,
        decoration: BoxDecoration(
          color:        Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.medical_services_outlined,
            size: 30, color: Colors.grey),
      );
}

class _FullPrescImage extends StatelessWidget {
  final String url;
  const _FullPrescImage({required this.url});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white)),
        body: Center(
          child: InteractiveViewer(
            child: Image.network(url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image,
                    color: Colors.white,
                    size:  48)),
          ),
        ),
      );
}