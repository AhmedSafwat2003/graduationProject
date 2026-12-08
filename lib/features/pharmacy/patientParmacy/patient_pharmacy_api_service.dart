
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PatientPharmacyApiService {
  static const String baseUrl = 'https://medix.runasp.net';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );

  static bool _initialized = false;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
    ));
  }

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ??
        prefs.getString('patient_access_token') ??
        prefs.getString('pharmacy_access_token');
  }

  // ─────────────────────────────────────────────
  // 1. NEAREST PHARMACIES
  //    Response includes: pharmacyId, pharmacyName, address, phone, distance
  //    distance is already in KM from API
  // ─────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getNearestPharmacies({
    required double latitude,
    required double longitude,
    double radius = 50,
  }) async {
    try {
      final r = await _dio.get(
        '/api/Patient/nearest-pharmacies',
        queryParameters: {
          'Latitude':  latitude,
          'Longitude': longitude,
          'Radius':    radius,
        },
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is List) {
        return List<Map<String, dynamic>>.from(r.data);
      }
      return [];
    } catch (e) {
      print('❌ getNearestPharmacies: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // 2. GET PHARMACY DASHBOARD (for rating)
  //    GET /api/Pharmacy/dashboard?pharmacyId={id}
  //    Returns: { averageRating, pendingOrders, ... }
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>?> getPharmacyDashboard(
      String pharmacyId) async {
    try {
      final r = await _dio.get(
        '/api/Pharmacy/dashboard',
        queryParameters: {'pharmacyId': pharmacyId},
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      return null;
    } catch (e) {
      print('❌ getPharmacyDashboard($pharmacyId): $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────
  // 3. SEND PRESCRIPTION
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> sendPrescription({
    required String pharmacyId,
    required String patientId,
    required File   prescriptionImg,
    String notes = '',
  }) async {
    try {
      final ext      = prescriptionImg.path.split('.').last.toLowerCase();
      final mimeType = ext == 'png' ? 'png' : 'jpeg';
      final formData = FormData.fromMap({
        'prescriptionImg': await MultipartFile.fromFile(
          prescriptionImg.path,
          filename:    prescriptionImg.path.split('/').last,
          contentType: MediaType('image', mimeType),
        ),
      });
      final r = await _dio.post(
        '/api/Pharmacy/prescription/$pharmacyId',
        queryParameters: {
          'patientId': patientId,
          if (notes.isNotEmpty) 'notes': notes,
        },
        data: formData,
        options: Options(
          headers:        {'Accept': '*/*'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 200 || r.statusCode == 201) {
        return {'success': true, 'message': 'تم إرسال الروشتة بنجاح!'};
      }
      return {'success': false, 'message': 'فشل إرسال الروشتة (${r.statusCode})'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ: $e'};
    }
  }

  // ─────────────────────────────────────────────
  // 4. GET PATIENT PRESCRIPTIONS
  // ─────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getPatientPrescriptions({
    required String patientId,
  }) async {
    try {
      final r = await _dio.get(
        '/api/Pharmacy/prescriptions/patient',
        queryParameters: {'patientId': patientId},
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is List) {
        return List<Map<String, dynamic>>.from(r.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // 5. MAKE RATING
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> makeRating({
    required String targetId,
    required String rating,
    String comment = '',
  }) async {
    try {
      final formData = FormData.fromMap({
        if (comment.isNotEmpty) 'Comment': comment,
      });
      final r = await _dio.post(
        '/api/Patient/MakingRate',
        queryParameters: {'TargetId': targetId, 'Rateing': rating},
        data: formData,
        options: Options(
          headers:        {'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 200 || r.statusCode == 201) {
        return {'success': true, 'message': 'تم حفظ التقييم'};
      }
      return {'success': false, 'message': 'فشل التقييم'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: $e'};
    }
  }

  // ─────────────────────────────────────────────
  // 6. MAKE COMMENT
  // ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> makeComment({
    required String targetId,
    required String comment,
  }) async {
    try {
      final formData = FormData.fromMap({'Comment': comment});
      final r = await _dio.post(
        '/api/Patient/MakingComment',
        queryParameters: {'TargetId': targetId},
        data: formData,
        options: Options(
          headers:        {'Accept': 'text/plain'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if (r.statusCode == 200 || r.statusCode == 201) {
        return {'success': true, 'message': 'تم حفظ التعليق'};
      }
      return {'success': false, 'message': 'فشل التعليق'};
    } catch (e) {
      return {'success': false, 'message': 'خطأ: $e'};
    }
  }

  // ─────────────────────────────────────────────
  // 7. GET PATIENT ORDERS
  // ─────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getPatientOrders() async {
    try {
      final r = await _dio.get(
        '/api/Patient/GetPatientOrders',
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is List) {
        return List<Map<String, dynamic>>.from(r.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ══════════════════════════════════════════════
  // CHAT ENDPOINTS
  // ══════════════════════════════════════════════

  // إنشاء/جلب محادثة — الـ API يرجع conversationId الموجود أو ينشئ جديد
  static Future<String?> getOrCreateConversation(String otherUserId) async {
    try {
      final r = await _dio.post(
        '/api/Chat/conversation/$otherUserId',
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is Map) {
        return r.data['conversationId']?.toString();
      }
      return null;
    } catch (e) {
      print('❌ getOrCreateConversation: $e');
      return null;
    }
  }

  // قائمة المحادثات — بترجع otherPartyId عشان نعرف إيه الصيدلية
  static Future<List<Map<String, dynamic>>> getConversations() async {
    try {
      final r = await _dio.get(
        '/api/Chat/conversations',
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is List) {
        return List<Map<String, dynamic>>.from(r.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // رسائل محادثة
  static Future<List<Map<String, dynamic>>> getMessages({
    required String conversationId,
    int pageNumber = 1,
    int pageSize   = 50,
  }) async {
    try {
      final r = await _dio.get(
        '/api/Chat/conversation/$conversationId/messages',
        queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (r.statusCode == 200 && r.data is Map) {
        final msgs = r.data['messages'];
        if (msgs is List) return List<Map<String, dynamic>>.from(msgs);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // إرسال رسالة نصية
  static Future<Map<String, dynamic>?> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    try {
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/message',
        data: {'text': text},
        options: Options(
          contentType:    'application/json',
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      if ((r.statusCode == 200 || r.statusCode == 201) && r.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // إرسال صورة في الشات
  static Future<Map<String, dynamic>?> sendImageMessage({
    required String conversationId,
    required File   image,
    String caption  = '',
  }) async {
    try {
      final ext      = image.path.split('.').last.toLowerCase();
      final mimeType = ext == 'png' ? 'png' : 'jpeg';
      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(
          image.path,
          filename:    image.path.split('/').last,
          contentType: MediaType('image', mimeType),
        ),
        if (caption.isNotEmpty) 'caption': caption,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/image',
        data:    formData,
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if ((r.statusCode == 200 || r.statusCode == 201) && r.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // إرسال ملف في الشات
  static Future<Map<String, dynamic>?> sendFileMessage({
    required String conversationId,
    required File   file,
    String caption  = '',
  }) async {
    try {
      final fileName = file.path.split('/').last;
      final ext      = fileName.split('.').last.toLowerCase();
      final mimeMap  = {
        'pdf':  MediaType('application', 'pdf'),
        'doc':  MediaType('application', 'msword'),
        'docx': MediaType('application',
            'vnd.openxmlformats-officedocument.wordprocessingml.document'),
        'xls':  MediaType('application', 'vnd.ms-excel'),
        'xlsx': MediaType('application',
            'vnd.openxmlformats-officedocument.spreadsheetml.sheet'),
        'txt':  MediaType('text', 'plain'),
      };
      final contentType =
          mimeMap[ext] ?? MediaType('application', 'octet-stream');
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename:    fileName,
          contentType: contentType,
        ),
        if (caption.isNotEmpty) 'caption': caption,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/file',
        data:    formData,
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if ((r.statusCode == 200 || r.statusCode == 201) && r.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      return null;
    } catch (e) {
      print('❌ sendFileMessage: $e');
      return null;
    }
  }

  // إرسال رسالة صوتية
  static Future<Map<String, dynamic>?> sendVoiceMessage({
    required String conversationId,
    required File   voiceFile,
    String duration = '',
  }) async {
    try {
      final fileName = voiceFile.path.split('/').last;
      final ext      = fileName.split('.').last.toLowerCase();
      final mimeMap  = {
        'mp3': MediaType('audio', 'mpeg'),
        'm4a': MediaType('audio', 'mp4'),
        'wav': MediaType('audio', 'wav'),
        'ogg': MediaType('audio', 'ogg'),
        'aac': MediaType('audio', 'aac'),
      };
      final contentType = mimeMap[ext] ?? MediaType('audio', 'mpeg');
      final formData = FormData.fromMap({
        'voice': await MultipartFile.fromFile(
          voiceFile.path,
          filename:    fileName,
          contentType: contentType,
        ),
        if (duration.isNotEmpty) 'duration': duration,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/voice',
        data:    formData,
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if ((r.statusCode == 200 || r.statusCode == 201) && r.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      return null;
    } catch (e) {
      print('❌ sendVoiceMessage: $e');
      return null;
    }
  }

  // حذف رسالة
  static Future<bool> deleteMessage(String messageId) async {
    try {
      final r = await _dio.delete(
        '/api/Chat/message/$messageId',
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      return r.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // تعديل رسالة
  static Future<bool> editMessage(String messageId, String newContent) async {
    try {
      final r = await _dio.put(
        '/api/Chat/message/$messageId',
        queryParameters: {'newContent': newContent},
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      return r.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  static Future<Map<String, dynamic>?> getPharmacyProfile(
    String pharmacyId) async {
  try {
    final r = await _dio.get(
      '/api/Pharmacy/profile',
      queryParameters: {
        'pharmacyId': pharmacyId,
      },
      options: Options(validateStatus: (s) => s != null && s < 600),
    );

    if (r.statusCode == 200 && r.data is Map) {
      return Map<String, dynamic>.from(r.data);
    }

    return null;
  } catch (e) {
    print(e);
    return null;
  }
}
}
