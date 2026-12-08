// lib/features/pharmacy/Parmacy/pharmacy_models.dart

class PharmacyProfile {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String governorate;
  final String city;
  final String? realImg;
  final String pharmacyLicense;
  final String? gender;
  final String? bd;
  final num rattingAverage;
  final double latitude;
  final double longitude;

  PharmacyProfile({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.governorate,
    required this.city,
    this.realImg,
    required this.pharmacyLicense,
    this.gender,
    this.bd,
    this.rattingAverage = 0,
    required this.latitude,
    required this.longitude,
  });

  factory PharmacyProfile.fromJson(Map<String, dynamic> json) {
    return PharmacyProfile(
      id:              json['id']?.toString() ?? '',
      name:            json['name']?.toString() ?? '',
      address:         json['address']?.toString() ?? '',
      phone:           json['phone']?.toString() ?? '',
      governorate:     json['governorate']?.toString() ?? '',
      city:            json['city']?.toString() ?? '',
      realImg:         json['realImg']?.toString(),
      pharmacyLicense: json['pharmacyLicense']?.toString() ?? '',
      gender:          json['gender']?.toString(),
      bd:              json['bd']?.toString(),
      rattingAverage:  json['rattingAverage'] ?? 0,
      latitude:        (json['latitude']  ?? 0.0).toDouble(),
      longitude:       (json['longitude'] ?? 0.0).toDouble(),
    );
  }
}

// ── Dashboard Stats ─────────────────────────────────────────
class DashboardStats {
  final int pendingOrders;
  final int lowStockCount;
  final num todaySales;
  final int totalInventory;
  final num averageRating;

  DashboardStats({
    required this.pendingOrders,
    required this.lowStockCount,
    required this.todaySales,
    required this.totalInventory,
    required this.averageRating,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      pendingOrders:  json['pendingOrders']  ?? 0,
      lowStockCount:  json['lowStockCount']  ?? 0,
      todaySales:     json['todaySales']     ?? 0,
      totalInventory: json['totalInventory'] ?? 0,
      averageRating:  json['averageRating']  ?? 0,
    );
  }
}

// ── Order Item ──────────────────────────────────────────────
class OrderItem {
  final String? inventoryId;
  final String? medicineName;
  final num price;
  final int quantity;

  OrderItem({
    this.inventoryId,
    this.medicineName,
    required this.price,
    required this.quantity,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      inventoryId:  json['inventoryId']?.toString(),
      medicineName: json['medicineName']?.toString(),
      price:        json['price']    ?? 0,
      quantity:     json['quantity'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'inventoryId':  inventoryId,
        'medicineName': medicineName,
        'price':        price,
        'quantity':     quantity,
      };
}

// ── Pharmacy Order ──────────────────────────────────────────
class PharmacyOrder {
  final String orderId;
  final num totalAmount;
  final String status;
  final String? invoiceId;
  final num invoiceTotalAmount;
  final String? paymentStatus;
  final String pharmacyName;
  final List<OrderItem> items;

  PharmacyOrder({
    required this.orderId,
    required this.totalAmount,
    required this.status,
    this.invoiceId,
    this.invoiceTotalAmount = 0,
    this.paymentStatus,
    required this.pharmacyName,
    this.items = const [],
  });

  factory PharmacyOrder.fromJson(Map<String, dynamic> json) {
    final itemsList = (json['items'] as List? ?? [])
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return PharmacyOrder(
      orderId:             json['orderId']?.toString() ?? '',
      totalAmount:         json['totalAmount']         ?? 0,
      status:              json['status']?.toString()  ?? '',
      invoiceId:           json['invoiceId']?.toString(),
      invoiceTotalAmount:  json['invoiceTotalAmount']  ?? 0,
      paymentStatus:       json['paymentStatus']?.toString(),
      pharmacyName:        json['pharmacyName']?.toString() ?? '',
      items:               itemsList,
    );
  }
}

// ── Prescription ─────────────────────────────────────────────
// ★ مصدر واحد للـ Prescription — لا تعرّفها في أي ملف تاني
class Prescription {
  final String id;
  final String patientId;
  final String? pharmacyId;       // nullable — بعض الـ responses بترجعه null
  final String prescriptionImg;
  final String? notes;
  final String status;
  final String createdAt;
  final String? pharmacyNotes;
  final String? orderId;
  final bool isDeleted;

  Prescription({
    required this.id,
    required this.patientId,
    this.pharmacyId,
    required this.prescriptionImg,
    this.notes,
    required this.status,
    required this.createdAt,
    this.pharmacyNotes,
    this.orderId,
    this.isDeleted = false,
  });

  factory Prescription.fromJson(Map<String, dynamic> j) => Prescription(
        id:              j['id']?.toString()              ?? '',
        patientId:       j['patientId']?.toString()       ?? '',
        pharmacyId:      j['pharmacyId']?.toString(),
        prescriptionImg: j['prescriptionImg']?.toString() ?? '',
        notes:           j['notes']?.toString(),
        status:          j['status']?.toString()          ?? '',
        createdAt:       j['createdAt']?.toString()       ?? '',
        pharmacyNotes:   j['pharmacyNotes']?.toString(),
        orderId:         j['orderId']?.toString(),
        isDeleted:       j['isDeleted'] as bool?          ?? false,
      );

  // ★ copyWith — مطلوب للـ optimistic update في prescriptions_page
  Prescription copyWith({
    String? status,
    String? pharmacyNotes,
    String? orderId,
    bool?   isDeleted,
  }) =>
      Prescription(
        id:              id,
        patientId:       patientId,
        pharmacyId:      pharmacyId,
        prescriptionImg: prescriptionImg,
        notes:           notes,
        status:          status         ?? this.status,
        createdAt:       createdAt,
        pharmacyNotes:   pharmacyNotes  ?? this.pharmacyNotes,
        orderId:         orderId        ?? this.orderId,
        isDeleted:       isDeleted      ?? this.isDeleted,
      );
}

// ── Top Drug ────────────────────────────────────────────────
class TopDrug {
  final String productName;
  final int totalQuantitySold;
  final num totalRevenue;

  TopDrug({
    required this.productName,
    required this.totalQuantitySold,
    required this.totalRevenue,
  });

  factory TopDrug.fromJson(Map<String, dynamic> json) => TopDrug(
        productName:       json['productName']?.toString()    ?? '',
        totalQuantitySold: json['totalQuantitySold']          ?? 0,
        totalRevenue:      json['totalRevenue']               ?? 0,
      );
}

// ── Peak Hour ───────────────────────────────────────────────
class PeakHour {
  final int hour;
  final int totalOrders;

  PeakHour({required this.hour, required this.totalOrders});

  factory PeakHour.fromJson(Map<String, dynamic> json) => PeakHour(
        hour:        json['hour']        ?? 0,
        totalOrders: json['totalOrders'] ?? 0,
      );
}

// ── Sales Report ────────────────────────────────────────────
class SalesReport {
  final num dailySales;
  final num weeklySales;
  final num monthlySales;
  final List<TopDrug> topDrugs;
  final List<PeakHour> peakHours;

  SalesReport({
    required this.dailySales,
    required this.weeklySales,
    required this.monthlySales,
    this.topDrugs  = const [],
    this.peakHours = const [],
  });

  factory SalesReport.fromJson(Map<String, dynamic> json) => SalesReport(
        dailySales:   json['dailySales']   ?? 0,
        weeklySales:  json['weeklySales']  ?? 0,
        monthlySales: json['monthlySales'] ?? 0,
        topDrugs: (json['topDrugs'] as List? ?? [])
            .map((d) => TopDrug.fromJson(d as Map<String, dynamic>))
            .toList(),
        peakHours: (json['peakHours'] as List? ?? [])
            .map((h) => PeakHour.fromJson(h as Map<String, dynamic>))
            .toList(),
      );
}

// ── User Comment ────────────────────────────────────────────
class UserComment {
  final String? patientId;
  final String? patientName;
  final String comment;
  final String createdAt;

  UserComment({
    this.patientId,
    this.patientName,
    required this.comment,
    required this.createdAt,
  });

  factory UserComment.fromJson(Map<String, dynamic> json) => UserComment(
        patientId:   json['patientId']?.toString(),
        patientName: json['patientName']?.toString(),
        comment:     json['comment']?.toString()   ?? '',
        createdAt:   json['createdAt']?.toString() ?? '',
      );
}