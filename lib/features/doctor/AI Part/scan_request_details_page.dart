import 'package:flutter/material.dart';
import 'scan_requests_service.dart';

class ScanRequestDetailsPage extends StatefulWidget {
  final String scanRequestId;
  final String patientName;

  const ScanRequestDetailsPage({
    super.key,
    required this.scanRequestId,
    required this.patientName,
  });

  @override
  State<ScanRequestDetailsPage> createState() =>
      _ScanRequestDetailsPageState();
}

class _ScanRequestDetailsPageState extends State<ScanRequestDetailsPage> {
  bool _loading = true;
  bool _actionLoading = false;
  Map<String, dynamic>? _details;
  Map<String, dynamic>? _aiResult;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final res =
          await ScanRequestsService.getScanDetails(widget.scanRequestId);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        final obj = res['obj'];
        debugPrint('=== GetScanDetails obj: $obj');
        debugPrint('=== images raw: ${obj?['images']}');
        setState(() => _details = obj);
      } else {
        _showError('فشل تحميل التفاصيل');
      }
    } catch (e) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── Actions ───────────────────────────────────────────────────────────────

  Future<void> _approve() async {
    if (!mounted) return;
    setState(() => _actionLoading = true);
    try {
      final res =
          await ScanRequestsService.approveRequest(widget.scanRequestId);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        _showSuccess('تم قبول الصور بنجاح');
        _loadDetails();
      } else {
        _showError(res['message'] ?? 'فشل القبول');
      }
    } catch (_) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _reject() async {
    final reason = await _showInputDialog(
      title: 'سبب الرفض',
      hint: 'أدخل سبب رفض الصور...',
    );
    if (reason == null || reason.trim().isEmpty) return;
    if (!mounted) return;

    setState(() => _actionLoading = true);
    try {
      final res = await ScanRequestsService.rejectRequest(
          widget.scanRequestId, reason);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        _showSuccess('تم رفض الصور');
        _loadDetails();
      } else {
        _showError(res['message'] ?? 'فشل الرفض');
      }
    } catch (_) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _cancel() async {
    final reason = await _showInputDialog(
      title: 'سبب الإلغاء',
      hint: 'أدخل سبب إلغاء الطلب...',
    );
    if (reason == null || reason.trim().isEmpty) return;
    if (!mounted) return;

    setState(() => _actionLoading = true);
    try {
      final res = await ScanRequestsService.cancelRequest(
          widget.scanRequestId, reason);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        _showSuccess('تم إلغاء الطلب');
        if (mounted) Navigator.pop(context, true);
      } else {
        _showError(res['message'] ?? 'فشل الإلغاء');
      }
    } catch (_) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _analyse() async {
    if (!mounted) return;
    setState(() {
      _actionLoading = true;
      _aiResult = null;
    });
    try {
      final res =
          await ScanRequestsService.analyseScan(widget.scanRequestId);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        setState(() => _aiResult = res['obj']);
        _loadDetails();
      } else {
        _showError(res['message'] ?? 'فشل التحليل');
      }
    } catch (_) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _publish() async {
    final note = await _showInputDialog(
      title: 'ملاحظة الطبيب',
      hint: 'أدخل ملاحظتك قبل النشر...',
    );
    if (note == null || note.trim().isEmpty) return;
    if (!mounted) return;

    setState(() => _actionLoading = true);
    try {
      final res = await ScanRequestsService.publishReport(
          widget.scanRequestId, note);
      if (!mounted) return;
      if (res['iSucsses'] == true) {
        _showSuccess('تم نشر التقرير للمريض');
        _loadDetails();
      } else {
        _showError(res['message'] ?? 'فشل النشر');
      }
    } catch (_) {
      if (!mounted) return;
      _showError('خطأ في الاتصال');
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  // ─── Image URL Extractor ───────────────────────────────────────────────────
  // السيرفر بيبعت Windows local path بدل URL:
  //   "D:\Sites\site54749\wwwroot\wwwroot\RequestedScanImage\xxx.jpg"
  // بنحوله لـ:
  //   "https://medix.runasp.net/RequestedScanImage/xxx.jpg"

  static const String _baseImageUrl = 'https://medix.runasp.net';
  static const String _imageFolder = 'RequestedScanImage';

  String _extractImageUrl(dynamic img) {
    if (img == null) return '';

    String raw = '';

    if (img is String) {
      raw = img.trim();
    } else if (img is Map) {
      final candidates = [
        'imageUrl', 'ImageUrl',
        'url',      'Url',
        'imagePath','ImagePath',
        'path',     'Path',
        'filePath', 'FilePath',
      ];
      for (final key in candidates) {
        final val = img[key];
        if (val != null && val.toString().trim().isNotEmpty) {
          raw = val.toString().trim();
          break;
        }
      }
      if (raw.isEmpty) {
        debugPrint('=== unknown image map shape: $img');
        return '';
      }
    }

    // لو URL كامل — ابعته زي ما هو
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }

    // لو Windows path — استخرج المسار النسبي من بعد wwwroot الثانية
    // مثال: D:\Sites\site54749\wwwroot\wwwroot\RequestedScanImage\abc.jpg
    //   → https://medix.runasp.net/RequestedScanImage/abc.jpg
    final normalized = raw.replaceAll('\\', '/');
    final folderIndex = normalized.indexOf('$_imageFolder/');
    if (folderIndex != -1) {
      final relativePath = normalized.substring(folderIndex);
      final url = '$_baseImageUrl/$relativePath';
      debugPrint('=== converted path → URL: $url');
      return url;
    }

    // آخر حل — خد اسم الملف بس
    final parts = normalized.split('/');
    final fileName = parts.last;
    if (fileName.isNotEmpty && fileName.contains('.')) {
      final url = '$_baseImageUrl/$_imageFolder/$fileName';
      debugPrint('=== fallback filename URL: $url');
      return url;
    }

    debugPrint('=== could not build URL from: $raw');
    return '';
  }

  // ─── Image Viewer ──────────────────────────────────────────────────────────

  void _openImageViewer(List<dynamic> images, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ImageViewerPage(
          images: images,
          initialIndex: initialIndex,
          scanRequestId: widget.scanRequestId,
          extractUrl: _extractImageUrl,
        ),
      ),
    );
  }

  // ─── Dialogs & Snackbars ───────────────────────────────────────────────────

  Future<String?> _showInputDialog({
    required String title,
    required String hint,
  }) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2A3A),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontFamily: 'Cairo')),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: const Color(0xFF0D1B2A),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF82)),
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('تأكيد',
                style:
                    TextStyle(color: Colors.white, fontFamily: 'Cairo')),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: const Color(0xFF4CAF82),
    ));
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: Colors.redAccent,
    ));
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1B2A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D1B2A),
          elevation: 0,
          title: Text(
            'تفاصيل طلب ${widget.patientName}',
            style: const TextStyle(
                color: Colors.white, fontFamily: 'Cairo', fontSize: 16),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              icon:
                  const Icon(Icons.refresh_rounded, color: Colors.white54),
              onPressed: _loadDetails,
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child:
                    CircularProgressIndicator(color: Color(0xFF4CAF82)))
            : _details == null
                ? const Center(
                    child: Text('لا توجد بيانات',
                        style: TextStyle(
                            color: Colors.white54,
                            fontFamily: 'Cairo')))
                : RefreshIndicator(
                    color: const Color(0xFF4CAF82),
                    backgroundColor: const Color(0xFF1E2A3A),
                    onRefresh: _loadDetails,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoCard(),
                          const SizedBox(height: 16),
                          _buildImagesSection(),
                          if (_aiResult != null) ...[
                            const SizedBox(height: 16),
                            _buildAiResultCard(_aiResult!),
                          ],
                          if (_details!['aiReport'] != null &&
                              _aiResult == null) ...[
                            const SizedBox(height: 16),
                            _buildStoredAiReport(),
                          ],
                          const SizedBox(height: 16),
                          if (_actionLoading)
                            const Center(
                                child: CircularProgressIndicator(
                                    color: Color(0xFF4CAF82)))
                          else
                            _buildActionButtons(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  // ─── Info Card ─────────────────────────────────────────────────────────────

  Widget _buildInfoCard() {
    final status = _details!['status']?.toString() ?? '';
    final aiModel = _details!['aiModelType'];
    final doctorNote = _details!['doctorNote']?.toString() ?? '';
    final expiration = _details!['expirationDate'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A3A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.medical_information,
                  color: Color(0xFF4CAF82)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('معلومات الطلب',
                    style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ),
              _buildStatusChip(status),
            ],
          ),
          const Divider(color: Colors.white12, height: 24),
          _infoRow('المريض', widget.patientName),
          _infoRow(
              'نوع التحليل', _translateModel(aiModel?.toString() ?? '')),
          if (doctorNote.isNotEmpty) _infoRow('ملاحظة الطبيب', doctorNote),
          if (expiration != null)
            _infoRow('تاريخ الانتهاء',
                expiration.toString().substring(0, 10)),
        ],
      ),
    );
  }

  // ─── Images Section ────────────────────────────────────────────────────────

  Widget _buildImagesSection() {
    final rawImages = _details!['images'];
    // ✅ Fix: normalize to List regardless of what the server sends
    final List<dynamic> images = rawImages is List ? rawImages : [];

    debugPrint('=== _buildImagesSection: ${images.length} images');
    for (int i = 0; i < images.length; i++) {
      final url = _extractImageUrl(images[i]);
      debugPrint('=== image[$i] url: "$url" | raw: ${images[i]}');
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A3A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.image, color: Color(0xFF4CAF82)),
              const SizedBox(width: 8),
              Text('الصور (${images.length})',
                  style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              if (images.isNotEmpty)
                const Text('اضغط للعرض والتحليل',
                    style: TextStyle(
                        color: Colors.white38,
                        fontFamily: 'Cairo',
                        fontSize: 11)),
            ],
          ),
          const SizedBox(height: 12),
          if (images.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1B2A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: const Column(
                children: [
                  Icon(Icons.image_not_supported_outlined,
                      color: Colors.white24, size: 40),
                  SizedBox(height: 8),
                  Text('لم يتم رفع صور بعد',
                      style: TextStyle(
                          color: Colors.white38,
                          fontFamily: 'Cairo')),
                ],
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(images.length, (index) {
                final imageUrl = _extractImageUrl(images[index]);

                return GestureDetector(
                  onTap: () => _openImageViewer(images, index),
                  child: Stack(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D1B2A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFF4CAF82), width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  // ✅ Fix: add headers for authenticated image loading
                                  headers: const {
                                    'accept': 'image/*',
                                  },
                                  errorBuilder: (_, error, __) {
                                    debugPrint(
                                        '=== Image load error for $imageUrl: $error');
                                    return const Center(
                                      child: Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.white38,
                                          size: 32),
                                    );
                                  },
                                  loadingBuilder: (_, child, progress) {
                                    if (progress == null) return child;
                                    return Center(
                                      child: CircularProgressIndicator(
                                        value: progress
                                                    .expectedTotalBytes !=
                                                null
                                            ? progress
                                                    .cumulativeBytesLoaded /
                                                progress.expectedTotalBytes!
                                            : null,
                                        strokeWidth: 2,
                                        color: const Color(0xFF4CAF82),
                                      ),
                                    );
                                  },
                                )
                              : const Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.image_outlined,
                                          color: Color(0xFF4CAF82),
                                          size: 28),
                                      SizedBox(height: 4),
                                      Text('لا URL',
                                          style: TextStyle(
                                              color: Colors.white24,
                                              fontSize: 9,
                                              fontFamily: 'Cairo')),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.open_in_full,
                              color: Colors.white, size: 12),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  // ─── AI Result Cards ───────────────────────────────────────────────────────

  Widget _buildAiResultCard(Map<String, dynamic> result) {
    final confidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
    final prediction = result['prediction']?.toString() ?? '-';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A3A2A), Color(0xFF1E2A3A)],
        ),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: const Color(0xFF4CAF82), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology, color: Color(0xFF4CAF82)),
              SizedBox(width: 8),
              Text('نتيجة الذكاء الاصطناعي',
                  style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow('التشخيص', prediction),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('نسبة الثقة: ',
                  style: TextStyle(
                      color: Colors.white54, fontFamily: 'Cairo')),
              Expanded(
                child: LinearProgressIndicator(
                  value: confidence / 100,
                  backgroundColor: Colors.white12,
                  color: _confidenceColor(confidence),
                ),
              ),
              const SizedBox(width: 8),
              Text('${confidence.toStringAsFixed(1)}%',
                  style: TextStyle(
                      color: _confidenceColor(confidence),
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStoredAiReport() {
    final report = _details!['aiReport'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A3A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.summarize_outlined, color: Colors.purple),
              SizedBox(width: 8),
              Text('تقرير AI المحفوظ',
                  style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(color: Colors.white12, height: 20),
          Text(report.toString(),
              style: const TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Cairo',
                  fontSize: 13)),
        ],
      ),
    );
  }

  // ─── Action Buttons ────────────────────────────────────────────────────────

  Widget _buildActionButtons() {
    final status = _details!['status']?.toString() ?? '';
    final hasReport = _details!['hasReport'] ?? false;

    if (status == 'Uploaded') {
      return Column(children: [
        _actionBtn('قبول الصور', Icons.check_circle,
            const Color(0xFF4CAF82), _approve),
        const SizedBox(height: 10),
        _actionBtn('رفض الصور', Icons.cancel, Colors.orange, _reject),
        const SizedBox(height: 10),
        _actionBtn(
            'إلغاء الطلب', Icons.block, Colors.redAccent, _cancel),
      ]);
    }

    if (status == 'Approved') {
      return Column(children: [
        _actionBtn('تشغيل التحليل الذكي', Icons.smart_toy,
            const Color(0xFF2196F3), _analyse),
        const SizedBox(height: 10),
        _actionBtn(
            'إلغاء الطلب', Icons.block, Colors.redAccent, _cancel),
      ]);
    }

    if (status == 'Analyzed') {
      return Column(children: [
        if (!hasReport)
          _actionBtn('نشر التقرير للمريض', Icons.publish,
              const Color(0xFF4CAF82), _publish),
        const SizedBox(height: 10),
        _actionBtn('إعادة التحليل', Icons.refresh, Colors.orange, _analyse),
      ]);
    }

    if (status == 'Pending') {
      return _actionBtn(
          'إلغاء الطلب', Icons.block, Colors.redAccent, _cancel);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A3A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            status == 'Cancelled' || status == 'Rejected'
                ? Icons.info_outline
                : Icons.check_circle,
            color: status == 'Cancelled' || status == 'Rejected'
                ? Colors.orange
                : const Color(0xFF4CAF82),
          ),
          const SizedBox(width: 8),
          Text(
            status == 'Cancelled'
                ? 'الطلب ملغي'
                : status == 'Rejected'
                    ? 'الطلب مرفوض'
                    : 'تم نشر التقرير',
            style: const TextStyle(
                color: Colors.white70, fontFamily: 'Cairo'),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  Widget _actionBtn(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.15),
          side: BorderSide(color: color, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon, color: color, size: 20),
        label: Text(label,
            style: TextStyle(
                color: color,
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w600)),
        onPressed: onTap,
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final map = {
      'Pending': [Colors.orange, 'قيد الانتظار'],
      'Uploaded': [Colors.blue, 'مرفوعة'],
      'Approved': [const Color(0xFF4CAF82), 'مقبولة'],
      'Analyzed': [Colors.purple, 'محللة'],
      'Rejected': [Colors.red, 'مرفوضة'],
      'Cancelled': [Colors.grey, 'ملغية'],
      'Published': [const Color(0xFF4CAF82), 'منشورة'],
    };
    final entry = map[status] ?? [Colors.grey, status];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (entry[0] as Color).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: entry[0] as Color),
      ),
      child: Text(entry[1] as String,
          style: TextStyle(
              color: entry[0] as Color,
              fontFamily: 'Cairo',
              fontSize: 12,
              fontWeight: FontWeight.w600)),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ',
              style: const TextStyle(
                  color: Colors.white54,
                  fontFamily: 'Cairo',
                  fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Cairo',
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Color _confidenceColor(double val) {
    if (val >= 80) return const Color(0xFF4CAF82);
    if (val >= 50) return Colors.orange;
    return Colors.redAccent;
  }

  String _translateModel(String model) {
    const intMap = {
      '0': 'كشف ورم المخ',
      '1': 'تصنيف سرطان الجلد',
      '2': 'أشعة الصدر',
      '3': 'تحليل CBC الدم',
    };
    const nameMap = {
      'BrainTumorDetection': 'كشف ورم المخ',
      'SkinCancerClassification': 'تصنيف سرطان الجلد',
      'ChestRayClassifcation': 'أشعة الصدر',
      'ChestXRay': 'أشعة الصدر',
      'CBCBloodTest': 'تحليل CBC الدم',
    };
    return nameMap[model] ??
        intMap[model] ??
        (model.isEmpty ? 'غير محدد' : model);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Image Viewer Page
// ══════════════════════════════════════════════════════════════════════════════

class _ImageViewerPage extends StatefulWidget {
  final List<dynamic> images;
  final int initialIndex;
  final String scanRequestId;
  final String Function(dynamic) extractUrl;

  const _ImageViewerPage({
    required this.images,
    required this.initialIndex,
    required this.scanRequestId,
    required this.extractUrl,
  });

  @override
  State<_ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<_ImageViewerPage> {
  late PageController _pageController;
  late int _currentIndex;
  bool _showControls = true;

  bool _analysingImage = false;
  Map<String, dynamic>? _imageAiResult;
  String? _selectedModel;

  static const List<Map<String, String>> _models = [
    {'key': 'brain-tumor', 'label': 'ورم المخ', 'icon': '🧠'},
    {'key': 'skin-cancer', 'label': 'سرطان الجلد', 'icon': '🔬'},
    {'key': 'chest-ray', 'label': 'أشعة الصدر', 'icon': '🫁'},
    {'key': 'cbc-blood-test', 'label': 'CBC الدم', 'icon': '🩸'},
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _analyseCurrentImage() async {
    if (_selectedModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اختار نوع التحليل الأول',
              style: TextStyle(fontFamily: 'Cairo')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _analysingImage = true;
      _imageAiResult = null;
    });

    try {
      final imageUrl = widget.extractUrl(widget.images[_currentIndex]);
      if (imageUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('لا يوجد رابط لهذه الصورة',
                  style: TextStyle(fontFamily: 'Cairo')),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // ✅ Updated call — no patientId or doctorNote
      final res = await ScanRequestsService.directAnalysisFromUrl(
        modelType: _selectedModel!,
        imageUrl: imageUrl, patientId: 'patientId',
      );

      if (!mounted) return;

      if (res['iSucsses'] == true) {
        setState(() => _imageAiResult = res['obj']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'فشل التحليل',
                style: const TextStyle(fontFamily: 'Cairo')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: $e',
              style: const TextStyle(fontFamily: 'Cairo')),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _analysingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── الصور (swipeable) ──────────────────────────────────────────
            GestureDetector(
              onTap: () =>
                  setState(() => _showControls = !_showControls),
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.images.length,
                onPageChanged: (i) {
                  if (!mounted) return;
                  setState(() {
                    _currentIndex = i;
                    _imageAiResult = null;
                  });
                },
                itemBuilder: (_, i) {
                  final url = widget.extractUrl(widget.images[i]);
                  return InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 5.0,
                    child: Center(
                      child: url.isNotEmpty
                          ? Image.network(
                              url,
                              fit: BoxFit.contain,
                              headers: const {'accept': 'image/*'},
                              errorBuilder: (_, error, __) {
                                debugPrint(
                                    '=== viewer image error $url: $error');
                                return Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                        Icons.broken_image_outlined,
                                        color: Colors.white38,
                                        size: 64),
                                    const SizedBox(height: 12),
                                    const Text('تعذر تحميل الصورة',
                                        style: TextStyle(
                                            color: Colors.white38,
                                            fontFamily: 'Cairo')),
                                    const SizedBox(height: 8),
                                    // ✅ show URL in debug to spot the issue
                                    Text(
                                      url.length > 60
                                          ? '${url.substring(0, 60)}...'
                                          : url,
                                      style: const TextStyle(
                                          color: Colors.white24,
                                          fontSize: 10),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                );
                              },
                            )
                          : const Center(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.image_outlined,
                                      color: Colors.white38, size: 64),
                                  SizedBox(height: 8),
                                  Text('لا يوجد رابط للصورة',
                                      style: TextStyle(
                                          color: Colors.white38,
                                          fontFamily: 'Cairo')),
                                ],
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),

            // ── Top Bar ───────────────────────────────────────────────────
            if (_showControls)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            'صورة ${_currentIndex + 1} / ${widget.images.length}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Cairo',
                                fontSize: 15),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
              ),

            // ── Bottom Panel: AI Analysis ──────────────────────────────────
            if (_showControls)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black, Colors.transparent],
                    ),
                  ),
                  padding:
                      const EdgeInsets.fromLTRB(16, 24, 16, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_imageAiResult != null)
                        _buildMiniResult(_imageAiResult!),
                      if (_imageAiResult != null)
                        const SizedBox(height: 12),
                      const Text('تحليل بالذكاء الاصطناعي:',
                          style: TextStyle(
                              color: Colors.white70,
                              fontFamily: 'Cairo',
                              fontSize: 12)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Row(
                          children: _models.map((m) {
                            final selected = _selectedModel == m['key'];
                            return GestureDetector(
                              onTap: () {
                                if (!mounted) return;
                                setState(() {
                                  _selectedModel = m['key'];
                                  _imageAiResult = null;
                                });
                              },
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 180),
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF4CAF82)
                                          .withOpacity(0.25)
                                      : Colors.white.withOpacity(0.1),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? const Color(0xFF4CAF82)
                                        : Colors.white24,
                                    width: selected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(m['icon']!,
                                        style: const TextStyle(
                                            fontSize: 14)),
                                    const SizedBox(width: 6),
                                    Text(m['label']!,
                                        style: TextStyle(
                                            color: selected
                                                ? const Color(
                                                    0xFF4CAF82)
                                                : Colors.white70,
                                            fontFamily: 'Cairo',
                                            fontSize: 12,
                                            fontWeight: selected
                                                ? FontWeight.bold
                                                : FontWeight
                                                    .normal)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _analysingImage
                                ? const Color(0xFF4CAF82)
                                    .withOpacity(0.4)
                                : const Color(0xFF4CAF82),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(14)),
                          ),
                          onPressed: _analysingImage
                              ? null
                              : _analyseCurrentImage,
                          icon: _analysingImage
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Icon(Icons.psychology,
                                  color: Colors.white),
                          label: Text(
                            _analysingImage
                                ? 'جاري التحليل...'
                                : 'تحليل هذه الصورة',
                            style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.bold,
                                fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Page Indicator ─────────────────────────────────────────────
            if (widget.images.length > 1 && _showControls)
              Positioned(
                top: kToolbarHeight + 48,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.images.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin:
                          const EdgeInsets.symmetric(horizontal: 3),
                      width: _currentIndex == i ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _currentIndex == i
                            ? const Color(0xFF4CAF82)
                            : Colors.white38,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniResult(Map<String, dynamic> result) {
    final confidence =
        (result['confidence'] as num?)?.toDouble() ?? 0.0;
    final prediction = result['prediction']?.toString() ?? '-';
    final color = confidence >= 80
        ? const Color(0xFF4CAF82)
        : confidence >= 50
            ? Colors.orange
            : Colors.redAccent;

    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        children: [
          Icon(Icons.psychology, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prediction,
                    style: TextStyle(
                        color: color,
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text(
                    'نسبة الثقة: ${confidence.toStringAsFixed(1)}%',
                    style: const TextStyle(
                        color: Colors.white60,
                        fontFamily: 'Cairo',
                        fontSize: 11)),
              ],
            ),
          ),
          SizedBox(
            width: 36,
            height: 36,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: confidence / 100,
                  backgroundColor: Colors.white12,
                  color: color,
                  strokeWidth: 3,
                ),
                Text('${confidence.toInt()}',
                    style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}