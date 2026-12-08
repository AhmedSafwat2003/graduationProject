
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';

class ScanRequestApiService {
  static const String _baseUrl = 'https://medix.runasp.net';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': '*/*'},
    ),
  );

  // ── GET: جلب كل طلبات الأشعة الخاصة بالمريض ──────────────────────────────
  // GET /api/PatientScanRequest/Patient/GetAllPatientRequests?status=Pending
  // الـ response: { "iSucsses": true, "obj": [...], "data": null, "errors": [] }
  static Future<Map<String, dynamic>> getAllPatientRequests({
    String status = 'Pending',
  }) async {
    try {
      final token = await LoginPatientApiService.getAccessToken();

      debugPrint('🔵 [ScanRequests] Fetching status=$status');

      final response = await _dio.get(
        '/api/PatientScanRequest/Patient/GetAllPatientRequests',
        queryParameters: {'status': status},
        options: Options(
          headers: {
            'accept': '*/*',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      debugPrint('📋 [ScanRequests] HTTP ${response.statusCode}');

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'انتهت الجلسة، يرجى تسجيل الدخول من جديد',
          'unauthorized': true,
        };
      }

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> requests = [];

        if (data is Map) {
          // ✅ الـ API يرجع البيانات في "obj" دايماً
          if (data['obj'] is List) {
            requests = data['obj'] as List;
          } else if (data['data'] is List) {
            requests = data['data'] as List;
          } else if (data['items'] is List) {
            requests = data['items'] as List;
          } else if (data['result'] is List) {
            requests = data['result'] as List;
          } else if (data['obj'] is Map) {
            requests = [data['obj']];
          }
        } else if (data is List) {
          requests = data;
        }

        debugPrint('📋 [ScanRequests] Parsed ${requests.length} requests for status=$status');

        return {
          'success': true,
          'data': requests,
        };
      }

      return {
        'success': false,
        'message': 'فشل جلب الطلبات (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── POST: رفع صور الأشعة ──────────────────────────────────────────────────
  // POST /api/PatientScanRequest/Patient/UploadImages?ScanRequestId=xxx
  // Response: { "iSucsses": true, "obj": "scanRequestId", ... }
  static Future<Map<String, dynamic>> uploadImages({
    required String scanRequestId,
    required List<File> images,
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      final token = await LoginPatientApiService.getAccessToken();

      // ✅ بناء الملفات بـ field name "Images" (array)
      final List<MapEntry<String, MultipartFile>> fileEntries = [];
      for (final file in images) {
        final filename = file.path.split('/').last;
        fileEntries.add(MapEntry(
          'Images',
          await MultipartFile.fromFile(file.path, filename: filename),
        ));
      }

      final formData = FormData()..files.addAll(fileEntries);

      debugPrint('📤 [UploadImages] ScanRequestId=$scanRequestId images=${images.length}');

      final response = await _dio.post(
        '/api/PatientScanRequest/Patient/UploadImages',
        queryParameters: {'ScanRequestId': scanRequestId},
        data: formData,
        options: Options(
          headers: {
            'accept': '*/*',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
        onSendProgress: onProgress,
      );

      debugPrint('📤 [UploadImages] HTTP ${response.statusCode}');
      debugPrint('📤 [UploadImages] Data: ${response.data}');

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'انتهت الجلسة، يرجى تسجيل الدخول من جديد',
          'unauthorized': true,
        };
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map) {
          // ✅ الـ API بيرجع iSucsses (بالغلطة الإملائية دي)
          final isSuccess = data['iSucsses'] == true ||
              data['isSuccess'] == true ||
              data['iSucsses'] == 'true';
          return {
            'success': isSuccess,
            'scanRequestId': data['obj']?.toString() ?? scanRequestId,
            'message': data['message'] ??
                (isSuccess ? 'تم رفع الصور بنجاح' : 'فشل رفع الصور'),
          };
        }
        return {'success': true, 'message': 'تم رفع الصور بنجاح'};
      }

      return {
        'success': false,
        'message': 'فشل رفع الصور (${response.statusCode})',
      };
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'خطأ: ${e.toString()}'};
    }
  }

  // ── Error Handler ──────────────────────────────────────────────────────────
  static Map<String, dynamic> _handleError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاتصال'};
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return {'success': false, 'message': 'انتهت مهلة الاستجابة'};
    }
    if (e.response != null) {
      final d = e.response?.data;
      String msg = 'حدث خطأ';
      if (d is Map) msg = d['message']?.toString() ?? d['title']?.toString() ?? msg;
      else if (d is String) msg = d;
      return {
        'success': false,
        'message': msg,
        'statusCode': e.response?.statusCode,
      };
    }
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }
}