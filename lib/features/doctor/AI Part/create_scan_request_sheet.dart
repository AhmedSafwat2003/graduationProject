// lib/features/doctor/create_scan_request_sheet.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'scan_requests_service.dart';

class CreateScanRequestSheet extends StatefulWidget {
  final String patientId;
  final String patientName;

  const CreateScanRequestSheet({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  static Future<bool> show(
    BuildContext context, {
    required String patientId,
    required String patientName,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateScanRequestSheet(
        patientId: patientId,
        patientName: patientName,
      ),
    );
    return result == true;
  }

  @override
  State<CreateScanRequestSheet> createState() => _CreateScanRequestSheetState();
}

class _CreateScanRequestSheetState extends State<CreateScanRequestSheet> {
  static const Color _green = Color(0xFF4CAF82);
  static const Color _bg    = Color(0xFF0D1B2A);
  static const Color _card  = Color(0xFF1E2A3A);

  String    _selectedModel = 'BrainTumorDetection';
  DateTime? _expDate;
  bool      _loading = false;

  final _noteCtrl = TextEditingController();

  static const List<Map<String, String>> _models = [
    {
      'key':   'BrainTumorDetection',
      'label': 'كشف ورم المخ',
      'icon':  '🧠',
      'desc':  'تحليل صور الرنين المغناطيسي للمخ',
    },
    {
      'key':   'SkinCancerClassification',
      'label': 'سرطان الجلد',
      'icon':  '🔬',
      'desc':  'تصنيف آفات الجلد بالذكاء الاصطناعي',
    },
    {
      'key':   'ChestXRay',
      'label': 'أشعة الصدر',
      'icon':  '🫁',
      'desc':  'تحليل أشعة X للصدر والرئتين',
    },
    {
      'key':   'CBCBloodTest',
      'label': 'CBC الدم',
      'icon':  '🩸',
      'desc':  'تحليل صورة الدم الكاملة CBC',
    },
  ];

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _green,
            surface: _card,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _expDate = picked);
  }

  // ✅ helper: يستخرج رسالة الخطأ من أي شكل يجي بيه الـ response
  String _extractErrorMsg(Map<String, dynamic> res) {
    // شكل 1: { "iSucsses": false, "errors": ["msg1", "msg2"] }  ← List
    final errorsRaw = res['errors'];
    if (errorsRaw is List && errorsRaw.isNotEmpty) {
      return errorsRaw
          .where((e) => e != null && e.toString().isNotEmpty)
          .join(' ');
    }

    // شكل 2: { "errors": { "AIModelType": ["msg"] } }  ← Map (ASP.NET validation)
    if (errorsRaw is Map) {
      final msgs = <String>[];
      errorsRaw.forEach((key, value) {
        if (value is List) {
          msgs.addAll(value.map((v) => v.toString()));
        } else {
          msgs.add(value.toString());
        }
      });
      if (msgs.isNotEmpty) return msgs.join(' | ');
    }

    // شكل 3: { "title": "One or more validation errors occurred." }
    final title = res['title']?.toString() ?? '';
    if (title.isNotEmpty) return title;

    // شكل 4: { "message": "..." }
    final message = res['message']?.toString() ?? '';
    if (message.isNotEmpty) return message;

    return 'فشل إنشاء الطلب';
  }

  Future<void> _submit() async {
    if (_loading) return;

    final rootMessenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    setState(() => _loading = true);

    try {
      final doctorNote = _noteCtrl.text.trim();

      debugPrint('=== CreateScanRequest ===');
      debugPrint('patientId: ${widget.patientId}');
      debugPrint('aiModelType: $_selectedModel');
      debugPrint('doctorNote: "$doctorNote"');
      debugPrint('expDate: $_expDate');

      final res = await ScanRequestsService.createRequest(
        patientId:      widget.patientId,
        doctorNote:     doctorNote.isEmpty ? ' ' : doctorNote,
        aiModelType:    _selectedModel,
        expirationDate: _expDate != null
            ? '${_expDate!.toIso8601String().substring(0, 10)}T12:00:00'
            : null,
      );

      debugPrint('response: $res');

      if (!mounted) return;

      // ✅ نتحقق من iSucsses أو status code 2xx
      final isSuccess = res['iSucsses'] == true ||
          (res['status'] != null &&
              (res['status'] as int) >= 200 &&
              (res['status'] as int) < 300);

      if (isSuccess) {
        rootMessenger.showSnackBar(
          SnackBar(
            content: Text('تم إنشاء طلب الأشعة بنجاح ✓',
                style: GoogleFonts.cairo(color: Colors.white)),
            backgroundColor: _green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
        nav.pop(true);
      } else {
        debugPrint('errors: ${res['errors']}');
        debugPrint('message: ${res['message']}');

        final displayMsg = _extractErrorMsg(res);

        if (mounted) setState(() => _loading = false);
        rootMessenger.showSnackBar(
          SnackBar(
            content: Text(displayMsg,
                style: GoogleFonts.cairo(color: Colors.white)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
        return;
      }
    } catch (e, stack) {
      debugPrint('EXCEPTION: $e');
      debugPrint('STACK: $stack');

      if (mounted) {
        rootMessenger.showSnackBar(
          SnackBar(
            content: Text('خطأ: $e',
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + bottomPadding),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add_chart_rounded,
                      color: _green, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('طلب أشعة جديد',
                          style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      Text(widget.patientName,
                          style: GoogleFonts.cairo(
                              color: _green,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white38),
                ),
              ]),
              const SizedBox(height: 20),
              _sectionLabel('نوع التحليل الطبي'),
              const SizedBox(height: 10),
              ..._models.map(_buildModelTile),
              const SizedBox(height: 20),
              _sectionLabel('ملاحظة للمريض (اختياري)'),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                maxLines: 3,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'أضف توجيهاتك أو ملاحظاتك للمريض...',
                  hintStyle: GoogleFonts.cairo(
                      color: Colors.white38, fontSize: 13),
                  prefixIcon: const Icon(Icons.note_alt_outlined,
                      color: _green, size: 20),
                  filled: true,
                  fillColor: _card,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Colors.white12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Colors.white12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _green, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _sectionLabel('تاريخ انتهاء الطلب (اختياري)'),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _expDate != null
                          ? _green.withOpacity(0.6)
                          : Colors.white12,
                    ),
                  ),
                  child: Row(children: [
                    Icon(Icons.calendar_month_rounded,
                        color: _expDate != null ? _green : Colors.white38,
                        size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _expDate != null
                            ? '${_expDate!.day}/${_expDate!.month}/${_expDate!.year}'
                            : 'اختر تاريخ انتهاء الطلب',
                        style: GoogleFonts.cairo(
                          color: _expDate != null
                              ? Colors.white
                              : Colors.white38,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (_expDate != null)
                      GestureDetector(
                        onTap: () => setState(() => _expDate = null),
                        child: const Icon(Icons.clear_rounded,
                            color: Colors.white38, size: 18),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    disabledBackgroundColor: _green.withOpacity(0.4),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.send_rounded,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 10),
                            Text('إرسال الطلب للمريض',
                                style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModelTile(Map<String, String> m) {
    final selected = _selectedModel == m['key'];
    return GestureDetector(
      onTap: () => setState(() => _selectedModel = m['key']!),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _green.withOpacity(0.1) : _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _green : Colors.white12,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: selected ? _green : Colors.white24, width: 2),
              color: selected ? _green : Colors.transparent,
            ),
            child: selected
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 12)
                : null,
          ),
          const SizedBox(width: 12),
          Text(m['icon']!, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m['label']!,
                    style: GoogleFonts.cairo(
                        color: selected ? _green : Colors.white,
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500)),
                Text(m['desc']!,
                    style: GoogleFonts.cairo(
                        color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: GoogleFonts.cairo(
            color: Colors.white54,
            fontSize: 13,
            fontWeight: FontWeight.w600),
      );
}