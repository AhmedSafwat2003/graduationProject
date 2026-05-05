import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class BloodTestService {
  // ضع رابط الـ API الخاص بك هنا
  static const String baseUrl = 'https://your-api-url.com/api';
  
  /// تحليل تحليل الدم (صورة أو PDF)
  static Future<Map<String, dynamic>> analyzeBloodTest(File file) async {
    try {
      // إنشاء multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/blood-test/analyze'),
      );

      // إضافة الملف
      var fileExtension = file.path.split('.').last.toLowerCase();
      String mimeType = fileExtension == 'pdf' 
          ? 'application/pdf' 
          : 'image/$fileExtension';
      
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: 'blood_test.$fileExtension',
        ),
      );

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
        throw Exception('فشل تحليل التحليل: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في الاتصال بالسيرفر: $e');
    }
  }

  /// مثال على البيانات المتوقعة من الـ API
  /// يمكنك تعديل هذه الدالة للتجربة بدون API حقيقي
  static Future<Map<String, dynamic>> analyzBloodTestMock(File file) async {
    // محاكاة تأخير الشبكة
    await Future.delayed(const Duration(seconds: 2));

    // بيانات تجريبية
    return {
      'success': true,
      'test_date': '2025-02-01',
      'patient_info': {
        'name': 'محمد أحمد',
        'age': 35,
        'gender': 'ذكر',
      },
      'results': [
        {
          'test_name': 'خلايا الدم الحمراء (RBC)',
          'value': '4.8',
          'unit': 'مليون/ميكروليتر',
          'normal_range': '4.5-5.5',
          'status': 'طبيعي',
          'status_color': 'green',
        },
        {
          'test_name': 'خلايا الدم البيضاء (WBC)',
          'value': '7.2',
          'unit': 'ألف/ميكروليتر',
          'normal_range': '4.0-11.0',
          'status': 'طبيعي',
          'status_color': 'green',
        },
        {
          'test_name': 'الهيموجلوبين (Hb)',
          'value': '13.5',
          'unit': 'جم/ديسيلتر',
          'normal_range': '13.0-17.0',
          'status': 'طبيعي',
          'status_color': 'green',
        },
        {
          'test_name': 'الصفائح الدموية',
          'value': '180',
          'unit': 'ألف/ميكروليتر',
          'normal_range': '150-400',
          'status': 'طبيعي',
          'status_color': 'green',
        },
        {
          'test_name': 'السكر الصائم',
          'value': '125',
          'unit': 'ملجم/ديسيلتر',
          'normal_range': '70-100',
          'status': 'مرتفع قليلاً',
          'status_color': 'orange',
        },
        {
          'test_name': 'الكوليسترول الكلي',
          'value': '210',
          'unit': 'ملجم/ديسيلتر',
          'normal_range': 'أقل من 200',
          'status': 'مرتفع قليلاً',
          'status_color': 'orange',
        },
      ],
      'summary': {
        'total_tests': 6,
        'normal': 4,
        'abnormal': 2,
        'overall_status': 'جيد مع بعض الملاحظات',
      },
      'recommendations': [
        'ينصح بمراجعة الطبيب لمناقشة نتائج السكر والكوليسترول',
        'الحفاظ على نظام غذائي صحي',
        'ممارسة الرياضة بانتظام',
        'إجراء فحص دوري كل 3-6 أشهر',
      ],
      'notes': 'النتائج بشكل عام جيدة مع وجود ارتفاع طفيف في السكر والكوليسترول. يُنصح بمراجعة الطبيب لوضع خطة متابعة.',
    };
  }
}