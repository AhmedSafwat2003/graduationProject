// lib/features/patient/BodyPatient/MedicalTests/upload_scan_images_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/tedical_tests/scan_request_api_service.dart';
import 'package:image_picker/image_picker.dart';

class UploadScanImagesPage extends StatefulWidget {
  final Map<String, dynamic> scanRequest;

  const UploadScanImagesPage({super.key, required this.scanRequest});

  @override
  State<UploadScanImagesPage> createState() => _UploadScanImagesPageState();
}

class _UploadScanImagesPageState extends State<UploadScanImagesPage>
    with TickerProviderStateMixin {
  final List<File> _selectedImages = [];
  bool _uploading = false;
  double _uploadProgress = 0.0;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // ─── ألوان ────────────────────────────────────────────
  static const Color _primary    = Color(0xFF0165FB);
  static const Color _primaryDark = Color(0xFF0050CC);
  static const Color _accent     = Color(0xFF4DA3FF);
  static const Color _bgLight    = Color(0xFFF0F6FF);
  static const Color _cardBg     = Colors.white;
  static const Color _textDark   = Color(0xFF0D1B3E);
  static const Color _textMuted  = Color(0xFF6B7FA3);
  static const Color _success    = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String get _scanRequestId =>
      widget.scanRequest['id']?.toString() ??
      widget.scanRequest['scanRequestId']?.toString() ?? '';

  String get _scanType =>
      widget.scanRequest['scanType']?.toString() ??
      widget.scanRequest['type']?.toString() ??
      widget.scanRequest['name']?.toString() ??
      'فحص أشعة';

  String get _doctorName =>
      widget.scanRequest['doctorName']?.toString() ??
      widget.scanRequest['doctor']?.toString() ?? '';

  String get _requestDate =>
      widget.scanRequest['requestDate']?.toString() ??
      widget.scanRequest['createdAt']?.toString() ??
      widget.scanRequest['date']?.toString() ?? '';

  // ── اختيار الصور من المعرض أو الكاميرا ─────────────────
  Future<void> _pickImages(ImageSource source) async {
    if (source == ImageSource.gallery) {
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(imageQuality: 85);
      if (picked.isNotEmpty) {
        setState(() {
          for (final xf in picked) {
            _selectedImages.add(File(xf.path));
          }
        });
      }
    } else {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _selectedImages.add(File(picked.path)));
      }
    }
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  // ── رفع الصور ────────────────────────────────────────────
  Future<void> _uploadImages() async {
    if (_selectedImages.isEmpty) {
      _snack('يرجى اختيار صورة واحدة على الأقل', isError: true);
      return;
    }
    if (_scanRequestId.isEmpty) {
      _snack('معرّف الطلب غير متوفر', isError: true);
      return;
    }

    setState(() {
      _uploading = true;
      _uploadProgress = 0.0;
    });

    try {
      final result = await ScanRequestApiService.uploadImages(
        scanRequestId: _scanRequestId,
        images: _selectedImages,
        onProgress: (sent, total) {
          if (total > 0) {
            setState(() => _uploadProgress = sent / total);
          }
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSuccessDialog();
      } else {
        _snack(result['message'] ?? 'فشل رفع الصور', isError: true);
      }
    } catch (e) {
      if (mounted) _snack('حدث خطأ غير متوقع', isError: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: _success.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: _success, size: 48),
              ),
              const SizedBox(height: 20),
              Text('تم الرفع بنجاح!',
                  style: GoogleFonts.cairo(
                      fontSize: 20, fontWeight: FontWeight.w700,
                      color: _textDark)),
              const SizedBox(height: 10),
              Text(
                'تم إرسال صور الأشعة بنجاح.\nسيتم مراجعتها من قِبَل الطبيب قريباً.',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 14, color: _textMuted,
                    height: 1.7),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // close dialog
                    Navigator.of(context).pop(true); // back to list & refresh
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('حسناً',
                      style: GoogleFonts.cairo(
                          fontSize: 16, fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: isError ? Colors.red.shade700 : _success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(12),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildRequestInfoCard(),
                  const SizedBox(height: 16),
                  _buildInstructionsCard(),
                  const SizedBox(height: 16),
                  _buildPickersRow(),
                  const SizedBox(height: 16),
                  if (_selectedImages.isNotEmpty) ...[
                    _buildImagesGrid(),
                    const SizedBox(height: 16),
                  ],
                  if (_selectedImages.isEmpty) _buildEmptyPlaceholder(),
                ],
              ),
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    centerTitle: true,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _primary),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text('رفع صور الأشعة',
        style: GoogleFonts.cairo(
            fontSize: 18, fontWeight: FontWeight.w700, color: _textDark)),
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: Colors.grey.shade100),
    ),
  );

  Widget _buildRequestInfoCard() => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [_primary, _primaryDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: _primary.withOpacity(0.3),
          blurRadius: 12, offset: const Offset(0, 4),
        ),
      ],
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Pending',
                  style: GoogleFonts.cairo(
                      fontSize: 11, color: Colors.white,
                      fontWeight: FontWeight.w600)),
            ),
            const Icon(Icons.medical_services_rounded,
                color: Colors.white70, size: 22),
          ],
        ),
        const SizedBox(height: 12),
        Text(_scanType,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
                fontSize: 20, fontWeight: FontWeight.w700,
                color: Colors.white)),
        if (_doctorName.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(_doctorName,
                  style: GoogleFonts.cairo(
                      fontSize: 14, color: Colors.white70)),
              const SizedBox(width: 6),
              const Icon(Icons.person_rounded,
                  color: Colors.white70, size: 16),
            ],
          ),
        ],
        if (_requestDate.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(_requestDate,
                  style: GoogleFonts.cairo(
                      fontSize: 12, color: Colors.white60)),
              const SizedBox(width: 6),
              const Icon(Icons.calendar_today_rounded,
                  color: Colors.white60, size: 14),
            ],
          ),
        ],
      ],
    ),
  );

  Widget _buildInstructionsCard() => Container(
    decoration: BoxDecoration(
      color: _cardBg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _accent.withOpacity(0.25)),
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('تعليمات الرفع',
                style: GoogleFonts.cairo(
                    fontSize: 15, fontWeight: FontWeight.w700,
                    color: _textDark)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _bgLight, shape: BoxShape.circle,
              ),
              child: const Icon(Icons.info_outline_rounded,
                  color: _primary, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...[
          'تأكد من وضوح الصورة وعدم وجود ظلال',
          'يُفضّل استخدام صيغة JPG أو PNG',
          'يمكنك رفع أكثر من صورة في نفس الوقت',
          'يُنصح بالتقاط الصورة في إضاءة جيدة',
        ].map((tip) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(tip,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: _textMuted, height: 1.5)),
              ),
              const SizedBox(width: 8),
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                  color: _primary, shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        )),
      ],
    ),
  );

  Widget _buildPickersRow() => Row(
    children: [
      Expanded(
        child: _PickerButton(
          icon: Icons.camera_alt_rounded,
          label: 'الكاميرا',
          onTap: () => _pickImages(ImageSource.camera),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _PickerButton(
          icon: Icons.photo_library_rounded,
          label: 'المعرض',
          onTap: () => _pickImages(ImageSource.gallery),
        ),
      ),
    ],
  );

  Widget _buildEmptyPlaceholder() => Container(
    height: 180,
    decoration: BoxDecoration(
      color: _cardBg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: _primary.withOpacity(0.2),
        style: BorderStyle.solid,
      ),
    ),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _pulseAnim,
            child: Icon(Icons.add_photo_alternate_outlined,
                size: 52, color: _primary.withOpacity(0.4)),
          ),
          const SizedBox(height: 10),
          Text('لم تختر أي صورة بعد',
              style: GoogleFonts.cairo(
                  fontSize: 14, color: _textMuted)),
          const SizedBox(height: 4),
          Text('اضغط على "الكاميرا" أو "المعرض" لإضافة صور',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 12, color: _textMuted)),
        ],
      ),
    ),
  );

  Widget _buildImagesGrid() => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: () => setState(() => _selectedImages.clear()),
              icon: const Icon(Icons.delete_sweep_rounded,
                  color: Colors.red, size: 18),
              label: Text('حذف الكل',
                  style: GoogleFonts.cairo(
                      color: Colors.red, fontSize: 13)),
            ),
            Text('${_selectedImages.length} صورة مختارة',
                style: GoogleFonts.cairo(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: _textDark)),
          ],
        ),
      ),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemCount: _selectedImages.length,
        itemBuilder: (_, i) => _ImageTile(
          file: _selectedImages[i],
          onRemove: () => _removeImage(i),
        ),
      ),
    ],
  );

  Widget _buildBottomBar() {
    final canUpload = _selectedImages.isNotEmpty && !_uploading;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_uploading) ...[
            Row(
              children: [
                Text('${(_uploadProgress * 100).toInt()}%',
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: _primary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _uploadProgress,
                      backgroundColor: _bgLight,
                      color: _primary,
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('جارٍ الرفع...',
                    style: GoogleFonts.cairo(
                        fontSize: 13, color: _textMuted)),
              ],
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: canUpload ? _uploadImages : null,
              icon: _uploading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : const Icon(Icons.cloud_upload_rounded,
                      color: Colors.white, size: 22),
              label: Text(
                _uploading ? 'جارٍ الرفع...' : 'رفع الصور',
                style: GoogleFonts.cairo(
                    fontSize: 17, fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: canUpload ? _primary : Colors.grey.shade300,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: canUpload ? 3 : 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── مكوّن صورة مع زر حذف ────────────────────────────────────────────────────
class _ImageTile extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;

  const _ImageTile({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(file, fit: BoxFit.cover),
        ),
        Positioned(
          top: 4, right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.close_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── زر الاختيار (كاميرا / معرض) ─────────────────────────────────────────────
class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  static const Color _primary = Color(0xFF0165FB);
  static const Color _bgLight = Color(0xFFF0F6FF);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _primary.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: _primary.withOpacity(0.08),
              blurRadius: 8, offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _primary, size: 22),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: _primary)),
          ],
        ),
      ),
    );
  }
}