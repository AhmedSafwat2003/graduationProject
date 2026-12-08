// lib/features/super_admin/dashboard/super_admin_core.dart
// ─── Constants + Models + API Service ───────────────────────────────────────

import 'package:dio/dio.dart';
import 'package:graduation_project/features/superAdmin/superAdminAuthentication/super_admin_api_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

const kPurple   = Color(0xFF7C3AED);
const kPurpleLt = Color(0xFFEDE9FE);
const kGreen    = Color(0xFF059669);
const kGreenLt  = Color(0xFFD1FAE5);
const kRed      = Color(0xFFDC2626);
const kRedLt    = Color(0xFFFEE2E2);
const kAmber    = Color(0xFFD97706);
const kAmberLt  = Color(0xFFFEF3C7);
const kBlue     = Color(0xFF2563EB);
const kBlueLt   = Color(0xFFDBEAFE);
const kBg       = Color(0xFFF8F7FF);
const kCard     = Colors.white;
const kBase     = 'https://medix.runasp.net';

// ─────────────────────────────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────────────────────────────
class AppStats {
  final int patients, doctors, pharmacies, orders;
  final double sales;
  AppStats({required this.patients, required this.doctors,
            required this.pharmacies, required this.orders, required this.sales});
  factory AppStats.fromJson(Map j) => AppStats(
    patients:   j['totalPatients']   ?? 0,
    doctors:    j['totalDoctors']    ?? 0,
    pharmacies: j['totalPharmacies'] ?? 0,
    orders:     j['totalOrders']     ?? 0,
    sales:      (j['totalSales']     ?? 0).toDouble(),
  );
}

class DoctorModel {
  final String id, fullName, email, gender, specialization;
  final int    age;
  final String? img;
  final bool   isBanned;
  DoctorModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.specialization,
    required this.age,
    this.img,
    this.isBanned = false,
  });
  factory DoctorModel.fromJson(Map j) => DoctorModel(
    id:             j['id']                   ?? '',
    fullName:       j['fullName']             ?? '',
    email:          j['email']                ?? '',
    gender:         j['gender']               ?? '',
    specialization: j['specializationTitle']  ?? j['specialization'] ?? '',
    age:            j['age']                  ?? 0,
    img:            j['img'],
    isBanned:       j['isBanned']             ?? false,
  );
}

// ── تم إضافة isBanned ──
class PatientModel {
  final String  id, fullName, email, gender;
  final String? img, governorate, city;
  final bool    isBanned;
  PatientModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    this.img,
    this.governorate,
    this.city,
    this.isBanned = false,
  });
  factory PatientModel.fromJson(Map j) => PatientModel(
    id:          j['id']          ?? '',
    fullName:    j['fullName']    ?? '',
    email:       j['email']       ?? '',
    gender:      j['gender']      ?? '',
    img:         j['img'],
    governorate: j['governorate'],
    city:        j['city'],
    isBanned:    j['isBanned']    ?? false,
  );
}

// ── تم إضافة isBanned ──
class PharmacyModel {
  final String  id, name, governorate, city, status;
  final String? realImg, address, phone, pharmacyLicense;
  final bool    isBanned;
  PharmacyModel({
    required this.id,
    required this.name,
    required this.governorate,
    required this.city,
    required this.status,
    this.realImg,
    this.address,
    this.phone,
    this.pharmacyLicense,
    this.isBanned = false,
  });
  factory PharmacyModel.fromJson(Map j) => PharmacyModel(
    id:              j['id']              ?? '',
    name:            j['name']            ?? '',
    governorate:     j['governorate']     ?? '',
    city:            j['city']            ?? '',
    status:          j['status']          ?? '',
    realImg:         j['realImg'],
    address:         j['address'],
    phone:           j['phone'],
    pharmacyLicense: j['pharmacyLicense'],
    isBanned:        j['isBanned']        ?? false,
  );
}

// ── NurseModel جديدة بالكامل ──
class NurseModel {
  final String  id, fullName, email, gender;
  final int     age;
  final String? img, governorate, city;
  final bool    isBanned;
  NurseModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.age,
    this.img,
    this.governorate,
    this.city,
    this.isBanned = false,
  });
  factory NurseModel.fromJson(Map j) => NurseModel(
    id:          j['id']          ?? '',
    fullName:    j['fullName']    ?? '',
    email:       j['email']       ?? '',
    gender:      j['gender']      ?? '',
    age:         j['age']         ?? 0,
    img:         j['img'],
    governorate: j['governorate'],
    city:        j['city'],
    isBanned:    j['isBanned']    ?? false,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// API SERVICE
// ─────────────────────────────────────────────────────────────────────────────
class SuperAdminApi {
  static late Dio _dio;

  static Future<void> init() async {
    final token = await SuperAdminApiService.getAccessToken();
    _dio = Dio(BaseOptions(
      baseUrl:        kBase,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ));
  }

  static Future<Options> _opts() async {
    final t = await SuperAdminApiService.getAccessToken();
    if (t == null || t.isEmpty) {
      await SuperAdminApiService.getRefreshToken();
    }
    final freshToken = await SuperAdminApiService.getAccessToken();
    return Options(headers: {
      'Accept':        'application/json',
      'Authorization': 'Bearer $freshToken',
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HTTP HELPERS
  // ─────────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> _get(String p,
      {Map<String, dynamic>? params}) async {
    try {
      final r = await _dio.get(p,
          queryParameters: params, options: await _opts());
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      debugPrint('❌ GET $p → ${e.response?.statusCode} | ${e.response?.data}');
      return {'ok': false, 'msg': e.response?.data?.toString() ?? e.message};
    }
  }

  static Future<Map<String, dynamic>> _put(String p,
      {Map<String, dynamic>? params, dynamic data}) async {
    try {
      final r = await _dio.put(p,
          queryParameters: params, data: data, options: await _opts());
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      debugPrint('❌ PUT $p → ${e.response?.statusCode} | ${e.response?.data}');
      return {'ok': false, 'msg': e.response?.data?.toString() ?? e.message};
    }
  }

  static Future<Map<String, dynamic>> _delete(String p,
      {Map<String, dynamic>? params}) async {
    try {
      final r = await _dio.delete(p,
          queryParameters: params, options: await _opts());
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      debugPrint('❌ DELETE $p → ${e.response?.statusCode} | ${e.response?.data}');
      return {'ok': false, 'msg': e.response?.data?.toString() ?? e.message};
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // STATS
  // ─────────────────────────────────────────────────────────────────────────
  static Future<AppStats?> getStats() async {
    final r = await _get('/api/SuperAdmin/stats');
    return r['ok'] ? AppStats.fromJson(r['data']) : null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DOCTORS
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<DoctorModel>> getAllDoctors() async {
    final r = await _get('/api/SuperAdmin/GetAllDoctors');
    if (!r['ok']) return [];
    return (r['data'] as List).map((e) => DoctorModel.fromJson(e)).toList();
  }

  static Future<bool> banDoctor(String id) async {
    final r = await _put(
      '/api/SuperAdmin/Ban&&DeleteDoctor',
      params: {'doctorId': id},
    );
    debugPrint('banDoctor($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  static Future<bool> deleteDoctor(String id) async {
    final r = await _put(
      '/api/SuperAdmin/Ban&&DeleteDoctor',
      params: {'doctorId': id},
    );
    debugPrint('deleteDoctor($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  static Future<bool> unBanDoctor(String id) async {
    final r = await _put(
      '/api/SuperAdmin/UnBanDoctor',
      params: {'doctorId': id},
    );
    debugPrint('unBanDoctor($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PATIENTS
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<PatientModel>> getAllPatients() async {
    final r = await _get('/api/SuperAdmin/GetAllPatients');
    if (!r['ok']) return [];
    return (r['data'] as List).map((e) => PatientModel.fromJson(e)).toList();
  }

  /// حظر المريض وحذفه
  static Future<bool> banPatient(String id) async {
    final r = await _put(
      '/api/SuperAdmin/Ban&&DeletePatient',
      params: {'patientId': id},
    );
    debugPrint('banPatient($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  /// رفع الحظر عن المريض
  static Future<bool> unBanPatient(String id) async {
    final r = await _put(
      '/api/SuperAdmin/UnBanPatient',
      params: {'patientId': id},
    );
    debugPrint('unBanPatient($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NURSES
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<NurseModel>> getAllNurses() async {
    final r = await _get('/api/SuperAdmin/GetAllNurses');
    if (!r['ok']) return [];
    return (r['data'] as List).map((e) => NurseModel.fromJson(e)).toList();
  }

  /// حظر الممرض وحذفه
  static Future<bool> banNurse(String id) async {
    final r = await _put(
      '/api/SuperAdmin/Ban&&DeleteNurse',
      params: {'nurseId': id},
    );
    debugPrint('banNurse($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  /// رفع الحظر عن الممرض
  static Future<bool> unBanNurse(String id) async {
    final r = await _put(
      '/api/SuperAdmin/UnBanNurse',
      params: {'nurseId': id},
    );
    debugPrint('unBanNurse($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PHARMACIES
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<PharmacyModel>> getAllPharmacies() async {
    final r = await _get('/api/SuperAdmin/GetAllPharmacies');
    if (!r['ok']) return [];
    return (r['data'] as List).map((e) => PharmacyModel.fromJson(e)).toList();
  }

  /// حظر الصيدلية وحذفها
  static Future<bool> banPharmacy(String id) async {
    final r = await _put(
      '/api/SuperAdmin/Ban&&DeletePharmacy',
      params: {'pharmacyId': id},
    );
    debugPrint('banPharmacy($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  /// رفع الحظر عن الصيدلية
  static Future<bool> unBanPharmacy(String id) async {
    final r = await _put(
      '/api/SuperAdmin/UnBanPharmacy',
      params: {'pharmacyId': id},
    );
    debugPrint('unBanPharmacy($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  static Future<bool> deletePharmacy(String id) async {
    final r = await _delete(
      '/api/SuperAdmin/DeletePharmacy',
      params: {'pharmacyId': id},
    );
    debugPrint('deletePharmacy($id) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ADMIN-INHERITED (قبول / رفض طلبات)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<Map>> getPendingDoctors({int page = 1}) async {
    final r = await _get('/api/Admin/GetPendingDoctors',
        params: {'page': page});
    if (!r['ok']) return [];
    return List<Map>.from(r['data']);
  }

  static Future<List<Map>> getConfirmedDoctors({int page = 1}) async {
    final r = await _get('/api/Admin/GetConfirmedDoctors',
        params: {'page': page});
    if (!r['ok']) return [];
    return List<Map>.from(r['data']);
  }

  static Future<Map?> getDoctorDetails(String id) async {
    final r = await _get('/api/Admin/GetDoctorDetails',
        params: {'doctorId': id});
    return r['ok'] ? r['data'] : null;
  }

  static Future<List<Map>> getPendingNurses({int page = 1}) async {
    final r = await _get('/api/Admin/GetPendingNurse',
        params: {'page': page});
    if (!r['ok']) return [];
    return List<Map>.from(r['data']);
  }

  static Future<List<Map>> getConfirmedNurses({int page = 1}) async {
    final r = await _get('/api/Admin/GetConfirmedNurse',
        params: {'page': page});
    if (!r['ok']) return [];
    return List<Map>.from(r['data']);
  }

  static Future<Map?> getNurseDetails(String id) async {
    final r = await _get('/api/Admin/GetNurseDetails',
        params: {'nurseId': id});
    return r['ok'] ? r['data'] : null;
  }

  static Future<List<Map>> getPharmaciesByStatus(String status,
      {int page = 1}) async {
    final r = await _get('/api/Admin/GetPharmacyByStatus',
        params: {'status': status, 'page': page});
    if (!r['ok']) return [];
    return List<Map>.from(r['data']);
  }

  static Future<Map?> getPharmacyDetails(String id) async {
    final r = await _get('/api/Admin/GetPharmacyDetails',
        params: {'pharmacyId': id});
    return r['ok'] ? r['data'] : null;
  }

  static Future<bool> changeStatus(String userId, String status) async {
    final r = await _put(
      '/api/Admin/ChangeStatus',
      params: {'userId': userId, 'status': status},
    );
    debugPrint('changeStatus($userId, $status) → ok=${r['ok']} | ${r['msg'] ?? r['data']}');
    return r['ok'];
  }
}