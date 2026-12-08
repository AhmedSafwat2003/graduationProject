import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'scan_requests_service.dart';

class DirectAnalysisPage extends StatefulWidget {
  const DirectAnalysisPage({super.key});

  @override
  State<DirectAnalysisPage> createState() => _DirectAnalysisPageState();
}

class _DirectAnalysisPageState extends State<DirectAnalysisPage> {
  String _selectedModel = 'brain-tumor';
  final List<File> _images = [];
  bool _loading = false;
  Map<String, dynamic>? _result;

  final List<Map<String, String>> _models = [
    {'key': 'brain-tumor', 'label': 'ورم المخ', 'icon': '🧠'},
    {'key': 'skin-cancer', 'label': 'سرطان الجلد', 'icon': '🔬'},
    {'key': 'chest-ray', 'label': 'أشعة الصدر', 'icon': '🫁'},
    {'key': 'cbc-blood-test', 'label': 'CBC الدم', 'icon': '🩸'},
  ];

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final isCbc = _selectedModel == 'cbc-blood-test';

    if (isCbc) {
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _images.clear();
          _images.add(File(picked.path));
        });
      }
    } else {
      final picked = await picker.pickMultiImage();
      if (picked.isNotEmpty) {
        setState(() {
          _images.addAll(picked.map((x) => File(x.path)));
        });
      }
    }
  }

  Future<void> _analyse() async {
    if (_images.isEmpty) {
      _showError('يرجى رفع صورة واحدة على الأقل');
      return;
    }

    setState(() {
      _loading = true;
      _result = null;
    });

    try {
      // ✅ التعديل: مش بنبعت PatientId أو DoctorNote
      final res = await ScanRequestsService.directAnalysis(
        modelType: _selectedModel,
        images: _images,
      );

      if (res['iSucsses'] == true) {
        setState(() => _result = res['obj']);
      } else {
        _showError(res['message'] ?? 'فشل التحليل');
      }
    } catch (e) {
      _showError('خطأ في الاتصال: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: Colors.redAccent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionLabel('اختر نوع التحليل'),
            const SizedBox(height: 10),
            _buildModelSelector(),
            const SizedBox(height: 20),
            _buildImagePicker(),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF82),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.smart_toy, color: Colors.white),
                label: Text(
                  _loading ? 'جاري التحليل...' : 'تحليل بالذكاء الاصطناعي',
                  style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
                onPressed: _loading ? null : _analyse,
              ),
            ),
            if (_result != null) ...[
              const SizedBox(height: 20),
              _buildResultCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildModelSelector() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _models.length,
      itemBuilder: (_, i) {
        final m = _models[i];
        final selected = _selectedModel == m['key'];
        return GestureDetector(
          onTap: () => setState(() {
            _selectedModel = m['key']!;
            _images.clear();
            _result = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF4CAF82).withOpacity(0.15)
                  : const Color(0xFF1E2A3A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? const Color(0xFF4CAF82) : Colors.white12,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(m['icon']!, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Text(
                  m['label']!,
                  style: TextStyle(
                    color:
                        selected ? const Color(0xFF4CAF82) : Colors.white70,
                    fontFamily: 'Cairo',
                    fontWeight:
                        selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagePicker() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A3A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.image, color: Color(0xFF4CAF82)),
              const SizedBox(width: 8),
              Text(
                _selectedModel == 'cbc-blood-test'
                    ? 'صورة التحليل (1 فقط)'
                    : 'صور الأشعة (يمكن رفع أكثر من صورة)',
                style: const TextStyle(
                    color: Colors.white, fontFamily: 'Cairo', fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_images.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._images.map((f) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(f,
                              width: 80, height: 80, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _images.remove(f)),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    )),
                if (_selectedModel != 'cbc-blood-test' || _images.isEmpty)
                  _addImageBox(),
              ],
            )
          else
            _addImageBox(),
        ],
      ),
    );
  }

  Widget _addImageBox() {
    return GestureDetector(
      onTap: _pickImages,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: const Color(0xFF0D1B2A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: const Color(0xFF4CAF82).withOpacity(0.5),
              style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate,
                color: Color(0xFF4CAF82), size: 28),
            Text('رفع',
                style:
                    TextStyle(color: Color(0xFF4CAF82), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final confidence = _result!['confidence'];
    final prediction = _result!['prediction'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A3A2A), Color(0xFF1E2A3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4CAF82), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology, color: Color(0xFF4CAF82), size: 24),
              SizedBox(width: 8),
              Text('نتيجة التحليل',
                  style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1B2A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              prediction?.toString() ?? '-',
              style: const TextStyle(
                  color: Color(0xFF4CAF82),
                  fontFamily: 'Cairo',
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('نسبة الثقة:',
                  style:
                      TextStyle(color: Colors.white70, fontFamily: 'Cairo')),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (confidence ?? 0) / 100,
                    backgroundColor: Colors.white12,
                    color: _confidenceColor(confidence ?? 0),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${confidence?.toStringAsFixed(2)}%',
                style: TextStyle(
                    color: _confidenceColor(confidence ?? 0),
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
            ],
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

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(
            color: Colors.white70,
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w600),
      );
}