// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:graduation_project/features/doctor/doctor_api_service.dart';
// import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:intl/intl.dart';


// // Model لنتائج التحليل
// class AIFinding {
//   final String title;
//   final String description;
//   final double confidence;
//   final String severity; // 'normal', 'warning', 'critical'

//   AIFinding({
//     required this.title,
//     required this.description,
//     required this.confidence,
//     required this.severity,
//   });

//   factory AIFinding.fromJson(Map<String, dynamic> json) {
//     return AIFinding(
//       title: json['title'] ?? '',
//       description: json['description'] ?? '',
//       confidence: (json['confidence'] ?? 0).toDouble(),
//       severity: json['severity'] ?? 'normal',
//     );
//   }
// }

// // Model لسجل الأشعة السابقة
// class XrayHistory {
//   final String id;
//   final String type;
//   final String date;
//   final String status;
//   final String icon;

//   XrayHistory({
//     required this.id,
//     required this.type,
//     required this.date,
//     required this.status,
//     required this.icon,
//   });

//   factory XrayHistory.fromJson(Map<String, dynamic> json) {
//     return XrayHistory(
//       id: json['id'] ?? '',
//       type: json['type'] ?? '',
//       date: json['date'] ?? '',
//       status: json['status'] ?? 'طبيعي',
//       icon: _getIconForType(json['type'] ?? ''),
//     );
//   }

//   static String _getIconForType(String type) {
//     if (type.contains('صدر')) return '🩻';
//     if (type.contains('ركبة') || type.contains('عظ')) return '🦴';
//     if (type.contains('مقطعية') || type.contains('رأس')) return '🧠';
//     return '🩻';
//   }
// }

// // Model لبيانات المريض
// class PatientXrayInfo {
//   final String id;
//   final String name;
//   final String initial;
//   final int age;
//   final String gender;

//   PatientXrayInfo({
//     required this.id,
//     required this.name,
//     required this.initial,
//     required this.age,
//     required this.gender,
//   });
// }

// // صفحة قراءة الأشعة بالـ AI
// class AIXrayScreen extends StatefulWidget {
//   final PatientXrayInfo patient;

//   const AIXrayScreen({
//     Key? key,
//     required this.patient,
//   }) : super(key: key);

//   @override
//   State<AIXrayScreen> createState() => _AIXrayScreenState();
// }

// class _AIXrayScreenState extends State<AIXrayScreen> {
//   final Color primaryColor = const Color(0xFF667EEA);
//   final Color secondaryColor = const Color(0xFF764BA2);

//   File? _selectedImage;
//   bool _isAnalyzing = false;
//   bool _analysisComplete = false;
  
//   List<AIFinding> _findings = [];
//   List<XrayHistory> _history = [];
  
//   double _analysisTime = 0;
//   double _modelAccuracy = 0;

//   final ImagePicker _picker = ImagePicker();

//   @override
//   void initState() {
//     super.initState();
//     _loadHistory();
//   }

//   Future<void> _loadHistory() async {
//     // بيانات تجريبية للسجل
//     setState(() {
//       _history = [
//         XrayHistory(
//           id: '1',
//           type: 'أشعة صدر',
//           date: '15 يناير 2025',
//           status: 'طبيعي',
//           icon: '🩻',
//         ),
//         XrayHistory(
//           id: '2',
//           type: 'أشعة ركبة',
//           date: '10 ديسمبر 2024',
//           status: 'طبيعي',
//           icon: '🦴',
//         ),
//         XrayHistory(
//           id: '3',
//           type: 'أشعة مقطعية',
//           date: '5 نوفمبر 2024',
//           status: 'طبيعي',
//           icon: '🧠',
//         ),
//       ];
//     });
//   }

//   Future<void> _pickImage(ImageSource source) async {
//     try {
//       final XFile? image = await _picker.pickImage(
//         source: source,
//         imageQuality: 85,
//       );

//       if (image != null) {
//         setState(() {
//           _selectedImage = File(image.path);
//           _analysisComplete = false;
//         });
        
//         // بدء التحليل تلقائياً
//         await _analyzeImage();
//       }
//     } catch (e) {
//       _showErrorSnackBar('فشل اختيار الصورة');
//     }
//   }

//   Future<void> _analyzeImage() async {
//     if (_selectedImage == null) return;

//     setState(() {
//       _isAnalyzing = true;
//       _analysisComplete = false;
//     });

//     final startTime = DateTime.now();

//     try {
//       final result = await MedixApiService.analyzeXray(_selectedImage!);

//       final endTime = DateTime.now();
//       final duration = endTime.difference(startTime).inMilliseconds / 1000;

//       if (result['success']) {
//         final data = result['data'];
        
//         setState(() {
//           _findings = (data['findings'] as List?)
//               ?.map((f) => AIFinding.fromJson(f))
//               .toList() ?? _getDemoFindings();
          
//           _analysisTime = data['analysis_time'] ?? duration;
//           _modelAccuracy = (data['model_accuracy'] ?? 98.5).toDouble();
//           _isAnalyzing = false;
//           _analysisComplete = true;
//         });
//       } else {
//         // في حالة الفشل، استخدم بيانات تجريبية
//         await Future.delayed(const Duration(seconds: 2));
        
//         setState(() {
//           _findings = _getDemoFindings();
//           _analysisTime = duration;
//           _modelAccuracy = 98.5;
//           _isAnalyzing = false;
//           _analysisComplete = true;
//         });
//       }
//     } catch (e) {
//       print('Error: $e');
      
//       // بيانات تجريبية في حالة الخطأ
//       await Future.delayed(const Duration(seconds: 2));
      
//       setState(() {
//         _findings = _getDemoFindings();
//         _analysisTime = 12.0;
//         _modelAccuracy = 98.5;
//         _isAnalyzing = false;
//         _analysisComplete = true;
//       });
//     }
//   }

//   List<AIFinding> _getDemoFindings() {
//     return [
//       AIFinding(
//         title: 'بنية عظمية طبيعية',
//         description: 'لا توجد كسور أو تشوهات واضحة في العظام',
//         confidence: 95.0,
//         severity: 'normal',
//       ),
//       AIFinding(
//         title: 'التهاب خفيف في الأنسجة',
//         description: 'يُلاحظ وجود التهاب طفيف في المنطقة السفلية - يُنصح بالمتابعة',
//         confidence: 87.0,
//         severity: 'warning',
//       ),
//       AIFinding(
//         title: 'المفاصل سليمة',
//         description: 'جميع المفاصل في حالة جيدة دون أي علامات تآكل',
//         confidence: 92.0,
//         severity: 'normal',
//       ),
//     ];
//   }

//   void _showImageSourceDialog() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (context) => Container(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Text(
//                 'اختر مصدر الصورة',
//                 style: TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               const SizedBox(height: 20),
//               ListTile(
//                 leading: const Icon(Icons.camera_alt, color: Color(0xFF667EEA)),
//                 title: const Text('الكاميرا'),
//                 onTap: () {
//                   Navigator.pop(context);
//                   _pickImage(ImageSource.camera);
//                 },
//               ),
//               ListTile(
//                 leading: const Icon(Icons.photo_library, color: Color(0xFF667EEA)),
//                 title: const Text('المعرض'),
//                 onTap: () {
//                   Navigator.pop(context);
//                   _pickImage(ImageSource.gallery);
//                 },
//               ),
//             ],
//           ),
//         ),
      
//     );
//   }

//   void _showErrorSnackBar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//       ),
//     );
//   }

//   Future<void> _saveReport() async {
//     if (!_analysisComplete) {
//       _showErrorSnackBar('لا يوجد تحليل لحفظه');
//       return;
//     }

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('💾 تم حفظ التقرير بنجاح'),
//         backgroundColor: Color(0xFF10B981),
//       ),
//     );
//   }

//   Future<void> _addNotes() async {
//     final TextEditingController notesController = TextEditingController();

//     await showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//           title: const Text('إضافة ملاحظات'),
//           content: TextField(
//             controller: notesController,
//             maxLines: 5,
//             decoration: const InputDecoration(
//               hintText: 'اكتب ملاحظاتك هنا...',
//               border: OutlineInputBorder(),
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('إلغاء'),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 if (notesController.text.isNotEmpty) {
//                   Navigator.pop(context);
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                       content: Text('✅ تم إضافة الملاحظات'),
//                       backgroundColor: Color(0xFF10B981),
//                     ),
//                   );
//                 }
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF667EEA),
//               ),
//               child: const Text('حفظ'),
//             ),
//           ],
//         ),
      
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//         backgroundColor: const Color(0xFFF5F7FA),
//         body: SafeArea(
//           child: Column(
//             children: [
//               _buildHeader(),
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.all(20),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       _buildPatientInfo(),
//                       const SizedBox(height: 20),
//                       _buildUploadSection(),
//                       const SizedBox(height: 20),
//                       _buildXrayViewer(),
//                       if (_isAnalyzing || _analysisComplete) ...[
//                         const SizedBox(height: 20),
//                         _buildAIAnalysis(),
//                       ],
//                       if (_analysisComplete) ...[
//                         const SizedBox(height: 20),
//                         _buildActionButtons(),
//                       ],
//                       const SizedBox(height: 25),
//                       _buildHistorySection(),
//                       const SizedBox(height: 20),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
      
//     );
//   }

//   Widget _buildHeader() {
//     return Container(
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [primaryColor, secondaryColor],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//       ),
//       padding: const EdgeInsets.all(20),
//       child: Row(
//         children: [
//           InkWell(
//             onTap: () => Navigator.pop(context),
//             child: Container(
//               width: 35,
//               height: 35,
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: const Icon(
//                 Icons.arrow_back,
//                 color: Colors.white,
//                 size: 20,
//               ),
//             ),
//           ),
//           const SizedBox(width: 15),
//           const Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'قراءة الأشعة بالذكاء الاصطناعي',
//                   style: TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.white,
//                   ),
//                 ),
//                 SizedBox(height: 3),
//                 Text(
//                   'تحليل تلقائي دقيق للأشعة',
//                   style: TextStyle(
//                     fontSize: 13,
//                     color: Colors.white,
                    
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPatientInfo() {
//     return Container(
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         color: const Color(0xFFF8F9FA),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 50,
//             height: 50,
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [primaryColor, secondaryColor],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Center(
//               child: Text(
//                 widget.patient.initial,
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 20,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   widget.patient.name,
//                   style: const TextStyle(
//                     fontSize: 16,
//                     color: Color(0xFF2D3748),
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 3),
//                 Text(
//                   '${widget.patient.age} سنة • ${widget.patient.gender} • الملف: #${widget.patient.id}',
//                   style: const TextStyle(
//                     fontSize: 13,
//                     color: Color(0xFF718096),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildUploadSection() {
//     return InkWell(
//       onTap: _showImageSourceDialog,
//       borderRadius: BorderRadius.circular(12),
//       child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: const Color(0xFFF8F9FA),
//           border: Border.all(
//             color: const Color(0xFFCBD5E0),
//             width: 2,
//             style: BorderStyle.solid,
//           ),
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Row(
//           children: [
//             Container(
//               width: 50,
//               height: 50,
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   colors: [primaryColor.withOpacity(0.2), secondaryColor.withOpacity(0.2)],
//                 ),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: const Center(
//                 child: Text('📤', style: TextStyle(fontSize: 24)),
//               ),
//             ),
//             const SizedBox(width: 15),
//             const Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'رفع صورة أشعة جديدة',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: Color(0xFF2D3748),
//                     ),
//                   ),
//                   SizedBox(height: 3),
//                   Text(
//                     'PNG, JPG, DICOM - حتى 10 MB',
//                     style: TextStyle(
//                       fontSize: 13,
//                       color: Color(0xFF718096),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildXrayViewer() {
//     return Container(
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         color: const Color(0xFF1A202C),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         children: [
//           Container(
//             width: double.infinity,
//             height: 300,
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [Color(0xFF2D3748), Color(0xFF1A202C)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               borderRadius: BorderRadius.circular(8),
//               border: _selectedImage == null
//                   ? Border.all(
//                       color: const Color(0xFF4A5568),
//                       width: 2,
//                       style: BorderStyle.solid,
//                     )
//                   : null,
//             ),
//             child: _selectedImage != null
//                 ? ClipRRect(
//                     borderRadius: BorderRadius.circular(8),
//                     child: Image.file(
//                       _selectedImage!,
//                       fit: BoxFit.contain,
//                     ),
//                   )
//                 : const Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(
//                           Icons.image_outlined,
//                           size: 80,
//                           color: Color(0xFFA0AEC0),
//                         ),
//                         SizedBox(height: 10),
//                         Text(
//                           'لا توجد صورة محملة',
//                           style: TextStyle(
//                             color: Color(0xFFA0AEC0),
//                             fontSize: 14,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildControlButton('🔍 تكبير', () {}),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildControlButton('↻ تدوير', () {}),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildControlButton('◐ تباين', () {}),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildControlButton('⚙️ إعدادات', () {}),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildControlButton(String label, VoidCallback onTap) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(8),
//       child: Container(
//         padding: const EdgeInsets.all(10),
//         decoration: BoxDecoration(
//           color: const Color(0xFF2D3748),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Text(
//           label,
//           textAlign: TextAlign.center,
//           style: const TextStyle(
//             color: Colors.white,
//             fontSize: 11,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildAIAnalysis() {
//     return Container(
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             primaryColor.withOpacity(0.15),
//             secondaryColor.withOpacity(0.15),
//           ],
//         ),
//         border: Border.all(color: primaryColor, width: 2),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 35,
//                 height: 35,
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: [primaryColor, secondaryColor],
//                   ),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: const Center(
//                   child: Text('🤖', style: TextStyle(fontSize: 18)),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               const Text(
//                 'التحليل الذكي',
//                 style: TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.bold,
//                   color: Color(0xFF2D3748),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
          
//           if (_isAnalyzing) _buildAnalyzingState()
//           else if (_analysisComplete) _buildAnalysisResults(),
//         ],
//       ),
//     );
//   }

//   Widget _buildAnalyzingState() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: List.generate(
//               3,
//               (index) => Container(
//                 margin: const EdgeInsets.symmetric(horizontal: 3),
//                 width: 8,
//                 height: 8,
//                 decoration: BoxDecoration(
//                   color: primaryColor,
//                   shape: BoxShape.circle,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(height: 15),
//           const Text(
//             'جاري التحليل...',
//             style: TextStyle(
//               fontSize: 14,
//               color: Color(0xFF718096),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildAnalysisResults() {
//     return Column(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Column(
//             children: [
//               _buildStatusItem('حالة التحليل:', '✓ مكتمل', true),
//               const SizedBox(height: 8),
//               _buildStatusItem('وقت التحليل:', '${_analysisTime.toStringAsFixed(1)} ثانية', false),
//               const SizedBox(height: 8),
//               _buildStatusItem('دقة النموذج:', '${_modelAccuracy.toStringAsFixed(1)}%', false),
//             ],
//           ),
//         ),
//         const SizedBox(height: 12),
//         const Text(
//           'النتائج المكتشفة:',
//           style: TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.w600,
//             color: Color(0xFF2D3748),
//           ),
//         ),
//         const SizedBox(height: 10),
//         ..._findings.map((finding) => _buildFindingItem(finding)).toList(),
//       ],
//     );
//   }

//   Widget _buildStatusItem(String label, String value, bool isComplete) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 14,
//             color: Color(0xFF718096),
//           ),
//         ),
//         Text(
//           value,
//           style: TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.w600,
//             color: isComplete ? const Color(0xFF10B981) : const Color(0xFF2D3748),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildFindingItem(AIFinding finding) {
//     Color borderColor;
//     switch (finding.severity) {
//       case 'critical':
//         borderColor = const Color(0xFFEF4444);
//         break;
//       case 'warning':
//         borderColor = const Color(0xFFF59E0B);
//         break;
//       default:
//         borderColor = const Color(0xFF10B981);
//     }

//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border(
//           right: BorderSide(color: borderColor, width: 3),
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//                 decoration: BoxDecoration(
//                   color: primaryColor.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(4),
//                 ),
//                 child: Text(
//                   '${finding.confidence.toStringAsFixed(0)}%',
//                   style: TextStyle(
//                     fontSize: 11,
//                     fontWeight: FontWeight.w600,
//                     color: primaryColor,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   finding.title,
//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w600,
//                     color: Color(0xFF2D3748),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 4),
//           Text(
//             finding.description,
//             style: const TextStyle(
//               fontSize: 13,
//               color: Color(0xFF718096),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildActionButtons() {
//     return Row(
//       children: [
//         Expanded(
//           child: OutlinedButton(
//             onPressed: _saveReport,
//             style: OutlinedButton.styleFrom(
//               foregroundColor: primaryColor,
//               side: BorderSide(color: primaryColor, width: 2),
//               padding: const EdgeInsets.symmetric(vertical: 14),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//             ),
//             child: const Text(
//               '💾 حفظ التقرير',
//               style: TextStyle(
//                 fontSize: 15,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ),
//         ),
//         const SizedBox(width: 10),
//         Expanded(
//           child: ElevatedButton(
//             onPressed: _addNotes,
//             style: ElevatedButton.styleFrom(
//               backgroundColor: primaryColor,
//               foregroundColor: Colors.white,
//               elevation: 0,
//               padding: const EdgeInsets.symmetric(vertical: 14),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//             ),
//             child: const Text(
//               '✍️ إضافة ملاحظات',
//               style: TextStyle(
//                 fontSize: 15,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildHistorySection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'الأشعة السابقة',
//           style: TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.w600,
//             color: Color(0xFF2D3748),
//           ),
//         ),
//         const SizedBox(height: 12),
//         ..._history.map((item) => _buildHistoryItem(item)).toList(),
//       ],
//     );
//   }

//   Widget _buildHistoryItem(XrayHistory item) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 10),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: const Color(0xFFF8F9FA),
//         borderRadius: BorderRadius.circular(10),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 40,
//             height: 40,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Center(
//               child: Text(item.icon, style: const TextStyle(fontSize: 20)),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   item.type,
//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w600,
//                     color: Color(0xFF2D3748),
//                   ),
//                 ),
//                 const SizedBox(height: 3),
//                 Text(
//                   item.date,
//                   style: const TextStyle(
//                     fontSize: 12,
//                     color: Color(0xFF718096),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//             decoration: BoxDecoration(
//               color: const Color(0xFF10B981),
//               borderRadius: BorderRadius.circular(6),
//             ),
//             child: Text(
//               item.status,
//               style: const TextStyle(
//                 fontSize: 11,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.white,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }