// lib/features/admin/services/admin_dashboard_service.dart
import 'package:dio/dio.dart';
import 'package:graduation_project/features/admin/AdminAuthentication/admin_api_service.dart';
import 'package:graduation_project/features/admin/models/admin_models.dart';

class AdminDashboardService {
  static const String _base = 'https://medix.runasp.net/api/Admin';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl:        'https://medix.runasp.net',
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers:        {'Accept': 'application/json'},
    ),
  );

  // ─── Auth header helper ───
  static Future<Options> _authOptions() async {
    final token = await AdminApiService.getAccessToken();
    return Options(headers: {
      'Authorization': 'Bearer $token',
      'Accept':        'application/json',
    });
  }

  // ════════════════════════════════════════════
  //  DOCTORS
  // ════════════════════════════════════════════

  static Future<List<DoctorSummary>> getPendingDoctors({int page = 1}) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetPendingDoctors',
        queryParameters: {'page': page},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is List) {
        return (resp.data as List)
            .map((e) => DoctorSummary.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ getPendingDoctors: $e');
      return [];
    }
  }

  static Future<List<DoctorSummary>> getConfirmedDoctors({int page = 1}) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetConfirmedDoctors',
        queryParameters: {'page': page},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is List) {
        return (resp.data as List)
            .map((e) => DoctorSummary.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ getConfirmedDoctors: $e');
      return [];
    }
  }

  static Future<DoctorDetails?> getDoctorDetails(String doctorId) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetDoctorDetails',
        queryParameters: {'doctorId': doctorId},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return DoctorDetails.fromJson(resp.data);
      }
      return null;
    } catch (e) {
      print('❌ getDoctorDetails: $e');
      return null;
    }
  }

  // ════════════════════════════════════════════
  //  NURSES
  // ════════════════════════════════════════════

  static Future<List<NurseSummary>> getPendingNurses({int page = 1}) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetPendingNurse',
        queryParameters: {'page': page},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is List) {
        return (resp.data as List)
            .map((e) => NurseSummary.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ getPendingNurses: $e');
      return [];
    }
  }

  static Future<List<NurseSummary>> getConfirmedNurses({int page = 1}) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetConfirmedNurse',
        queryParameters: {'page': page},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is List) {
        return (resp.data as List)
            .map((e) => NurseSummary.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ getConfirmedNurses: $e');
      return [];
    }
  }

  static Future<NurseDetails?> getNurseDetails(String nurseId) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetNurseDetails',
        queryParameters: {'nurseId': nurseId},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return NurseDetails.fromJson(resp.data);
      }
      return null;
    } catch (e) {
      print('❌ getNurseDetails: $e');
      return null;
    }
  }

  // ════════════════════════════════════════════
  //  PHARMACIES
  // ════════════════════════════════════════════

  /// status: 'Pending' | 'Accepted' | 'Rejected' | null (all)
  static Future<List<PharmacySummary>> getPharmaciesByStatus({
    String? status,
    int page = 1,
  }) async {
    try {
      final Map<String, dynamic> params = {'page': page};
      if (status != null) params['status'] = status;

      final resp = await _dio.get(
        '/api/Admin/GetPharmacyByStatus',
        queryParameters: params,
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is List) {
        return (resp.data as List)
            .map((e) => PharmacySummary.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      print('❌ getPharmaciesByStatus: $e');
      return [];
    }
  }

  static Future<PharmacyDetails?> getPharmacyDetails(String pharmacyId) async {
    try {
      final resp = await _dio.get(
        '/api/Admin/GetPharmacyDetails',
        queryParameters: {'pharmacyId': pharmacyId},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return PharmacyDetails.fromJson(resp.data);
      }
      return null;
    } catch (e) {
      print('❌ getPharmacyDetails: $e');
      return null;
    }
  }

  // ════════════════════════════════════════════
  //  CHANGE STATUS  (Doctor / Nurse / Pharmacy)
  // ════════════════════════════════════════════

  /// status: 'Pending' | 'Accepted' | 'Rejected'
  static Future<Map<String, dynamic>> changeStatus({
    required String userId,
    required String status,
  }) async {
    try {
      final resp = await _dio.put(
        '/api/Admin/ChangeStatus',
        queryParameters: {'userId': userId, 'status': status},
        options: await _authOptions(),
      );
      if (resp.statusCode == 200) {
        return {'success': true, 'message': 'تم تغيير الحالة بنجاح'};
      }
      return {'success': false, 'message': 'فشل تغيير الحالة'};
    } on DioException catch (e) {
      final msg = e.response?.data?.toString() ?? 'خطأ في الاتصال';
      return {'success': false, 'message': msg};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}