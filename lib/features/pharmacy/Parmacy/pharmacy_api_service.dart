import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:http/http.dart' as http;
import 'api_constants.dart';

class PharmacyApiService {
  static Future<Map<String, String>> _getHeaders() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'accept': '*/*',
    };
  }

  // ── Profile ─────────────────────────────────────────────────
  static Future<PharmacyProfile> getProfile() async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/Pharmacy/profile'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return PharmacyProfile.fromJson(json.decode(response.body));
    }
    throw Exception(
        'Failed to load profile (${response.statusCode}): ${response.body}');
  }

  // ── Dashboard ───────────────────────────────────────────────
  static Future<DashboardStats> getDashboard(String pharmacyId) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConstants.baseUrl}/Pharmacy/dashboard?pharmacyId=$pharmacyId'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return DashboardStats.fromJson(json.decode(response.body));
    }
    throw Exception(
        'Dashboard error (${response.statusCode}): ${response.body}');
  }

  // ── Orders ───────────────────────────────────────────────────
  static Future<List<PharmacyOrder>> getOrders() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/Pharmacy/GetPharmacyOrders'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list;
      if (decoded is List) {
        list = decoded;
      } else if (decoded is Map && decoded.containsKey('data')) {
        list = decoded['data'] as List;
      } else if (decoded is Map && decoded.containsKey('\$values')) {
        list = decoded['\$values'] as List;
      } else {
        list = [decoded];
      }
      return list.map((item) => PharmacyOrder.fromJson(item)).toList();
    }
    throw Exception(
        'Orders error (${response.statusCode}): ${response.body}');
  }

  // ── Orders by Status ─────────────────────────────────────────
  static Future<List<PharmacyOrder>> getOrdersByStatus(String status) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConstants.baseUrl}/Pharmacy/pharmacy/GetPharmacyOrdersByStatus/filter?status=$status'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List ? decoded : [];
      return list.map((item) => PharmacyOrder.fromJson(item)).toList();
    }
    throw Exception(
        'Filter orders error (${response.statusCode}): ${response.body}');
  }

  // ── Prescriptions ────────────────────────────────────────────
  // FIX endpoint: /GetPharmacyPrescriptions?pharmacyId= (was /prescriptions/{id})
  static Future<List<Prescription>> getPrescriptions(
      String pharmacyId) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConstants.baseUrl}/Pharmacy/GetPharmacyPrescriptions?pharmacyId=$pharmacyId'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      List<dynamic> list;
      if (decoded is List) {
        list = decoded;
      } else if (decoded is Map && decoded.containsKey('\$values')) {
        list = decoded['\$values'] as List;
      } else if (decoded is Map && decoded.containsKey('data')) {
        list = decoded['data'] as List;
      } else {
        // لو جه object واحد
        list = [decoded];
      }

      return list
          .map((model) => Prescription.fromJson(model as Map<String, dynamic>))
          .toList();
    }
    throw Exception(
        'Prescriptions error (${response.statusCode}): ${response.body}');
  }

  // ── Update Prescription Status ────────────────────────────────
  // لما الحالة Confirmed لازم تبعت items في الـ body
  static Future<bool> updatePrescriptionStatus(
    String id,
    String status,
    String notes, {
    List<OrderItem>? items,
  }) async {
    final itemsBody = items != null
        ? items.map((i) => i.toJson()).toList()
        : <Map<String, dynamic>>[];

    final response = await http.patch(
      Uri.parse(
        '${ApiConstants.baseUrl}/Pharmacy/prescription/$id/status'
        '?status=${Uri.encodeComponent(status)}'
        '&pharmacyNotes=${Uri.encodeComponent(notes)}',
      ),
      headers: await _getHeaders(),
      body: json.encode(itemsBody),
    );

    debugPrint('UpdatePrescription status: ${response.statusCode}');
    debugPrint('UpdatePrescription body: ${response.body}');

    return response.statusCode == 200;
  }

  // ── Update Location ──────────────────────────────────────────
  static Future<bool> updateLocation(double lat, double lng) async {
    final response = await http.patch(
      Uri.parse(
          '${ApiConstants.baseUrl}/Pharmacy/UpdatePharmacyLocation?latitude=$lat&longitude=$lng'),
      headers: await _getHeaders(),
    );
    return response.statusCode == 200;
  }

  // ── Sales Report ─────────────────────────────────────────────
  static Future<SalesReport> getSalesReport(String pharmacyId) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConstants.baseUrl}/Pharmacy/GetSalesReport?pharmacyId=$pharmacyId'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return SalesReport.fromJson(json.decode(response.body));
    }
    throw Exception(
        'Sales report error (${response.statusCode}): ${response.body}');
  }
}