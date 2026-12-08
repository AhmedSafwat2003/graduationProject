import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _baseUrl = 'https://medix.runasp.net/api';

class ScanRequestsService {
  // ─── Auth ──────────────────────────────────────────────────────────────────

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('doctor_access_token');
  }

  static Future<Map<String, String>> _authHeaders(
      {bool multipart = false}) async {
    final token = await _getToken();
    final headers = <String, String>{
      'accept': '*/*',
      'Authorization': 'Bearer $token',
    };
    if (!multipart) headers['Content-Type'] = 'application/json';
    return headers;
  }

  // ─── Safe JSON Decode ──────────────────────────────────────────────────────

  static Map<String, dynamic> _safeJsonDecode(String body, int statusCode) {
    final trimmed = body.trim();
    debugPrint(
        '=== HTTP $statusCode | body: "${trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed}"');

    if (trimmed.isEmpty) {
      final success = statusCode >= 200 && statusCode < 300;
      return {
        'iSucsses': success,
        'message': success ? 'تم بنجاح' : 'استجابة فارغة من السيرفر',
        'obj': null,
        'data': null,
        'errors': [],
      };
    }

    try {
      return jsonDecode(trimmed) as Map<String, dynamic>;
    } catch (_) {
      return {
        'iSucsses': false,
        'message': 'استجابة غير متوقعة من السيرفر',
        'obj': null,
        'data': null,
        'errors': [trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed],
      };
    }
  }

  // ─── Create Scan Request ───────────────────────────────────────────────────

  static Future<Map<String, dynamic>> createRequest({
    required String patientId,
    required String doctorNote,
    required String aiModelType,
    String? expirationDate,
  }) async {
    final headers = await _authHeaders(multipart: true);

    final queryParams = <String, String>{
      'PatientId': patientId,
      'DoctorNote': doctorNote,
    };
    if (expirationDate != null) queryParams['ExpirationDate'] = expirationDate;

    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/CreateRequest')
            .replace(queryParameters: queryParams);

    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(headers);
    request.fields['AIModelType'] = aiModelType;

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    return _safeJsonDecode(body, streamed.statusCode);
  }

  // ─── Get All Doctor Requests ───────────────────────────────────────────────

  static Future<Map<String, dynamic>> getAllRequests({String? status}) async {
    final headers = await _authHeaders();
    final params = <String, String>{};
    if (status != null && status.isNotEmpty) params['status'] = status;

    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/GetAllDoctorRequests')
            .replace(queryParameters: params.isNotEmpty ? params : null);

    final res = await http.get(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Get Scan Details ──────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getScanDetails(
      String scanRequestId) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/GetScanDetails')
            .replace(queryParameters: {'scanRequestId': scanRequestId});
    final res = await http.get(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Approve ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> approveRequest(
      String scanRequestId) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/approve')
            .replace(queryParameters: {'ScanRequestId': scanRequestId});
    final res = await http.put(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Reject ────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> rejectRequest(
      String scanRequestId, String reason) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/reject')
            .replace(queryParameters: {'ScanRequestId': scanRequestId});
    final res =
        await http.put(uri, headers: headers, body: jsonEncode(reason));
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Cancel ────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> cancelRequest(
      String scanRequestId, String cancelReason) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/cancel')
            .replace(queryParameters: {
      'scanRequestId': scanRequestId,
      'CancelReason': cancelReason,
    });
    final res = await http.put(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Analyse Scan Request ──────────────────────────────────────────────────

  static Future<Map<String, dynamic>> analyseScan(
      String scanRequestId) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/AnalysisScanRequest')
            .replace(queryParameters: {'scanRequestId': scanRequestId});
    final res = await http.post(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Publish ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> publishReport(
      String scanRequestId, String doctorNote) async {
    final headers = await _authHeaders();
    final uri =
        Uri.parse('$_baseUrl/PatientScanRequest/Doctor/publish')
            .replace(queryParameters: {
      'scanRequestId': scanRequestId,
      'DoctorNote': doctorNote,
    });
    final res = await http.post(uri, headers: headers);
    return _safeJsonDecode(res.body, res.statusCode);
  }

  // ─── Direct Analysis — من ملفات محلية (صفحة Direct Analysis) ──────────────
  // ✅ التعديل: شيلنا PatientId و DoctorNote — السيرفر مش بيطلبهم

  static Future<Map<String, dynamic>> directAnalysis({
    required String modelType,
    required List<File> images,
  }) async {
    final headers = await _authHeaders(multipart: true);
    final uri = Uri.parse('$_baseUrl/AiModelsControllers/$modelType');

    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(headers);

    final fieldName = modelType == 'cbc-blood-test' ? 'Image' : 'Images';
    for (final file in images) {
      request.files
          .add(await http.MultipartFile.fromPath(fieldName, file.path));
    }

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    return _safeJsonDecode(body, streamed.statusCode);
  }

  // ─── Direct Analysis — من URL صورة موجودة في السيرفر ─────────────────────
  /// يُستخدم من صفحة تفاصيل الطلب لما الدكتور يضغط على صورة ويحللها مباشرة.
  /// بيعمل download للصورة من الـ URL ثم يبعتها multipart للـ AI endpoint.
  // ✅ التعديل: شيلنا patientId و doctorNote — السيرفر مش بيطلبهم

  static Future<Map<String, dynamic>> directAnalysisFromUrl({
    required String modelType,
    required String imageUrl, required String patientId, required ,
  }) async {
    try {
      // 1. تحميل الصورة من الـ URL
      debugPrint('=== directAnalysisFromUrl: downloading $imageUrl');
      final imageResponse = await http.get(Uri.parse(imageUrl));
      if (imageResponse.statusCode != 200) {
        return {
          'iSucsses': false,
          'message': 'تعذر تحميل الصورة من السيرفر',
          'obj': null,
          'errors': ['HTTP ${imageResponse.statusCode}'],
        };
      }

      final imageBytes = imageResponse.bodyBytes;

      // 2. تحديد امتداد الصورة من الـ URL أو الـ Content-Type
      String fileName = 'image.jpg';
      final contentType =
          imageResponse.headers['content-type'] ?? 'image/jpeg';
      if (imageUrl.contains('.png') || contentType.contains('png')) {
        fileName = 'image.png';
      } else if (imageUrl.contains('.webp') || contentType.contains('webp')) {
        fileName = 'image.webp';
      }

      // 3. بناء الـ multipart request
      final headers = await _authHeaders(multipart: true);
      final uri = Uri.parse('$_baseUrl/AiModelsControllers/$modelType');

      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);

      final fieldName = modelType == 'cbc-blood-test' ? 'Image' : 'Images';
      request.files.add(http.MultipartFile.fromBytes(
        fieldName,
        imageBytes,
        filename: fileName,
      ));

      debugPrint(
          '=== directAnalysisFromUrl: sending to $modelType | field=$fieldName | size=${imageBytes.length}');

      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      return _safeJsonDecode(body, streamed.statusCode);
    } catch (e) {
      debugPrint('=== directAnalysisFromUrl ERROR: $e');
      return {
        'iSucsses': false,
        'message': 'خطأ أثناء التحليل: $e',
        'obj': null,
        'errors': [e.toString()],
      };
    }
  }
}