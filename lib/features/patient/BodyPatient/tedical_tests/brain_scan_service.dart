import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class BrainScanService {
  // ضع رابط الـ API الخاص بك هنا
  static const String baseUrl = 'https://your-api-url.com/api';
  
  /// تحليل أشعة المخ (عدة صور)
  static Future<Map<String, dynamic>> analyzeBrainScans(List<File> images) async {
    try {
      // إنشاء multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/brain-scan/analyze'),
      );

      // إضافة جميع الصور
      for (int i = 0; i < images.length; i++) {
        var file = images[i];
        var fileExtension = file.path.split('.').last.toLowerCase();
        
        request.files.add(
          await http.MultipartFile.fromPath(
            'images', // اسم الحقل في الـ API
            file.path,
            filename: 'brain_scan_${i + 1}.$fileExtension',
          ),
        );
      }

      // إضافة بيانات إضافية إذا لزم الأمر
      request.fields['image_count'] = images.length.toString();

      // يمكنك إضافة headers إضافية إذا لزم الأمر
      // request.headers['Authorization'] = 'Bearer YOUR_TOKEN';

      // إرسال الطلب
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        // نجح التحليل
        return json.decode(response.body);
      } else {
        // فشل التحليل
        throw Exception('فشل تحليل الأشعة: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في الاتصال بالسيرفر: $e');
    }
  }

  /// مثال على البيانات المتوقعة من الـ API
  /// يمكنك تعديل هذه الدالة للتجربة بدون API حقيقي
  static Future<Map<String, dynamic>> analyzeBrainScansMock(List<File> images) async {
    // محاكاة تأخير الشبكة
    await Future.delayed(const Duration(seconds: 3));

    // بيانات تجريبية
    return {
      'success': true,
      'scan_date': '2025-02-01',
      'images_analyzed': images.length,
      'patient_info': {
        'name': 'فاطمة محمد',
        'age': 42,
        'gender': 'أنثى',
      },
      'scan_type': 'MRI',
      'analysis': {
        'overall_status': 'طبيعي',
        'confidence_score': 0.92,
        'findings': [
          {
            'category': 'البنية العامة',
            'status': 'طبيعي',
            'description': 'البنية العامة للمخ طبيعية بدون وجود أي تشوهات هيكلية',
            'severity': 'none',
            'color': 'green',
          },
          {
            'category': 'المادة البيضاء',
            'status': 'طبيعي',
            'description': 'المادة البيضاء تظهر بشكل طبيعي بدون علامات مرضية',
            'severity': 'none',
            'color': 'green',
          },
          {
            'category': 'المادة الرمادية',
            'status': 'طبيعي',
            'description': 'المادة الرمادية في حالة جيدة بدون أي علامات ضمور',
            'severity': 'none',
            'color': 'green',
          },
          {
            'category': 'البطينات الدماغية',
            'status': 'طبيعي',
            'description': 'البطينات الدماغية بحجم طبيعي ومتناظرة',
            'severity': 'none',
            'color': 'green',
          },
          {
            'category': 'الأوعية الدموية',
            'status': 'ملاحظة بسيطة',
            'description': 'وجود علامات طفيفة جداً للتغيرات الوعائية الدقيقة المرتبطة بالعمر',
            'severity': 'minimal',
            'color': 'yellow',
          },
        ],
        'detected_anomalies': [],
        'brain_regions': [
          {
            'region': 'الفص الجبهي',
            'status': 'طبيعي',
            'details': 'لا توجد علامات على وجود آفات أو تغيرات غير طبيعية',
          },
          {
            'region': 'الفص الجداري',
            'status': 'طبيعي',
            'details': 'البنية والحجم طبيعيان',
          },
          {
            'region': 'الفص الصدغي',
            'status': 'طبيعي',
            'details': 'لا توجد علامات على الضمور أو التغيرات المرضية',
          },
          {
            'region': 'الفص القفوي',
            'status': 'طبيعي',
            'details': 'البنية طبيعية بدون ملاحظات',
          },
          {
            'region': 'المخيخ',
            'status': 'طبيعي',
            'details': 'المخيخ يظهر بشكل طبيعي',
          },
          {
            'region': 'جذع الدماغ',
            'status': 'طبيعي',
            'details': 'لا توجد علامات على وجود آفات',
          },
        ],
      },
      'statistics': {
        'total_findings': 5,
        'normal': 4,
        'needs_attention': 1,
        'critical': 0,
      },
      'recommendations': [
        'النتائج بشكل عام طبيعية ومطمئنة',
        'التغيرات الوعائية الطفيفة المكتشفة هي شائعة في هذا العمر',
        'يُنصح بالحفاظ على نمط حياة صحي للوقاية من تطور التغيرات الوعائية',
        'المتابعة الدورية كل سنتين كافية في الوضع الحالي',
        'ممارسة الرياضة بانتظام والتحكم في ضغط الدم مهمان',
      ],
      'ai_confidence': {
        'overall': 92,
        'structure_analysis': 95,
        'anomaly_detection': 90,
        'region_segmentation': 93,
      },
      'clinical_notes': 'الأشعة لا تظهر أي علامات مقلقة. التغيرات الوعائية الدقيقة المكتشفة هي ضمن الحدود الطبيعية للعمر. يُنصح بالمتابعة الروتينية والحفاظ على نمط حياة صحي.',
      'next_steps': [
        'استشارة طبيب الأعصاب إذا ظهرت أعراض جديدة',
        'المتابعة الدورية حسب توصية الطبيب',
        'الحفاظ على التحكم في عوامل الخطر الوعائية',
      ],
    };
  }
}