// lib/features/patient/BodyPatient/Doctor/medix_api_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════════
// MODELS
// ══════════════════════════════════════════════════════════════════

class SpecializationModel {
  final String id;
  final String name;
  const SpecializationModel({required this.id, required this.name});

  factory SpecializationModel.fromJson(Map<String, dynamic> json) =>
      SpecializationModel(
        id:   (json['id']   ?? '').toString(),
        name: (json['name'] ?? '').toString(),
      );
}

class DoctorModel {
  final String  id;
  final String  fullName;
  final String  userName;
  final String  email;
  final String  gender;
  final String? img;
  final int     age;
  final String  governorate;
  final String  city;
  final String  address;
  final double  rattingAverage;
  final String? bio;
  final String  phone;
  final List<String> clincNumbers;
  final String?      experence;
  final String?      degree;
  // ✅ السعر — موجود في DoctorModel أصلاً (مستخدم في specializations_page)
  final num?     price;
  final num?     consultationFee;
  // ✅ جديد — لازمين عشان نحسب "الأقرب" محلياً من GetDoctorsBySearch
  // بدل الاعتماد على endpoint منفصل (nearest-doctors) كان بيسبب
  // التأخير وعدم ثبات ظهور الصورة
  final double?  latitude;
  final double?  longitude;

  const DoctorModel({
    required this.id,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    required this.age,
    required this.governorate,
    required this.city,
    required this.address,
    required this.rattingAverage,
    this.bio,
    required this.phone,
    required this.clincNumbers,
    this.experence,
    this.degree,
    this.price,
    this.consultationFee,
    this.latitude,
    this.longitude,
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) => DoctorModel(
    id:             json['id']?.toString()          ?? '',
    fullName:       (json['fullName']?.toString()   ?? '').replaceAll('_', ' '),
    userName:       json['userName']?.toString()    ?? '',
    email:          json['email']?.toString()       ?? '',
    gender:         json['gender']?.toString()      ?? '',
img: (json['img']?.toString().isNotEmpty == true) ? json['img']?.toString() : null,
    age:            (json['age'] as num?)?.toInt()  ?? 0,
    governorate:    json['governorate']?.toString() ?? '',
    city:           json['city']?.toString()        ?? '',
    address:        json['address']?.toString()     ?? '',
    rattingAverage: (json['rattingAverage'] as num?)?.toDouble() ?? 0.0,
    bio:            json['bio']?.toString(),
    phone:          json['phone']?.toString()       ?? '',
    clincNumbers: List<String>.from(
      json['clincNumbers'] ?? json['clinicNumbers'] ?? [],
    ),
    experence: (json['experence'] ?? json['experience'])?.toString(),
    degree:    json['degree']?.toString(),
    price:           json['price'] as num?,
    consultationFee: (json['consultationFee'] ?? json['price']) as num?,
    // ✅ جديد — latitude/longitude من نفس الـ response
    latitude:  (json['latitude']  as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

typedef DoctorFromApi = DoctorModel;

// ── Doctor Details (Admin endpoint + merged price/img/rating) ──
class DoctorDetailsModel {
  final String  id;
  final String? ssn;
  final String  fullName;
  final String  userName;
  final String  email;
  final String  gender;
  final String? img;
  final String? bd;
  final int     age;
  final String  governorate;
  final String  address;
  final String  city;
  final String? crediateImg;
  final String? phone;
  final String? experence;
  final String? degree;
  final String? certificationImg;
  final String? specialization;
  final double  rattingAverage;
  final String? bio;
  final List<String> clincNumbers;
  // ✅ FIX: الحقول دي كانت ناقصة بالكامل من الموديل ده، فحتى لو
  // الـ API رجّعت السعر، الشاشة كانت بتعرض فاضي لأن الموديل مكنش بيقرأه
  final num?     price;
  final num?     consultationFee;
  final double?  latitude;
  final double?  longitude;

  const DoctorDetailsModel({
    required this.id,
    this.ssn,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    this.bd,
    required this.age,
    required this.governorate,
    required this.address,
    required this.city,
    this.crediateImg,
    this.phone,
    this.experence,
    this.degree,
    this.certificationImg,
    this.specialization,
    this.rattingAverage = 0.0,
    this.bio,
    this.clincNumbers = const [],
    this.price,
    this.consultationFee,
    this.latitude,
    this.longitude,
  });

  factory DoctorDetailsModel.fromJson(Map<String, dynamic> json) =>
      DoctorDetailsModel(
        id:               json['id']?.toString()               ?? '',
        ssn:              json['ssn']?.toString(),
        fullName:         (json['fullName']?.toString()        ?? '').replaceAll('_', ' '),
        userName:         json['userName']?.toString()         ?? '',
        email:            json['email']?.toString()            ?? '',
        gender:           json['gender']?.toString()           ?? '',
        img:              json['img']?.toString(),
        bd:               json['bd']?.toString(),
        age:              (json['age'] as num?)?.toInt()       ?? 0,
        governorate:      json['governorate']?.toString()      ?? '',
        address:          json['address']?.toString()          ?? '',
        city:             json['city']?.toString()             ?? '',
        crediateImg:      json['crediateImg']?.toString(),
        phone:            json['phone']?.toString(),
        experence:        (json['experence'] ?? json['experience'])?.toString(),
        degree:           json['degree']?.toString(),
        certificationImg: json['certificationImg']?.toString(),
        specialization:   json['specialization']?.toString(),
        rattingAverage:   (json['rattingAverage'] as num?)?.toDouble() ?? 0.0,
        bio:              json['bio']?.toString(),
        clincNumbers:     List<String>.from(
          json['clincNumbers'] ?? json['clinicNumbers'] ?? [],
        ),
        // ✅ السعر — بياخد price أو consultationFee (أيهما متاح)
        price:            json['price'] as num?,
        consultationFee:  (json['consultationFee'] ?? json['price']) as num?,
        latitude:         (json['latitude']  as num?)?.toDouble(),
        longitude:        (json['longitude'] as num?)?.toDouble(),
      );

  // ✅ Helper موحّد للسعر — تستخدمه الشاشة بدل القراءة المباشرة
  num get effectivePrice => price ?? consultationFee ?? 0;
}

// ══════════════════════════════════════════════════════════════════
// ✅ FIX 1: PatientAppointmentModel — أضفنا id
// ══════════════════════════════════════════════════════════════════
class PatientAppointmentModel {
  final String id;           // ✅ appointment ID للإلغاء
  final String date;
  final Map<String, dynamic> startTime;
  final Map<String, dynamic> endTime;
  final String status;
  final String type;
  final String paymentStatus;
  final String doctorName;

  const PatientAppointmentModel({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.type,
    required this.paymentStatus,
    required this.doctorName,
  });

  factory PatientAppointmentModel.fromJson(Map<String, dynamic> json) {
    // ✅ id — جرب كل الأسماء الممكنة
    final id = (json['id'] ??
            json['Id'] ??
            json['appointmentId'] ??
            json['AppointmentId'] ??
            '')
        .toString()
        .trim();

    // type
    String typeStr = 'clinic';
    final rawType = json['type'] ?? json['bookingType'] ?? json['BookingType'];
    if (rawType is int) {
      typeStr = rawType == 1 ? 'online' : 'clinic';
    } else if (rawType != null) {
      typeStr = rawType.toString();
    }

    // status
    String statusStr = 'Pending';
    final rawStatus = json['status'] ?? json['Status'];
    if (rawStatus is int) {
      statusStr = ['Pending','Confirmed','Cancelled','Completed']
          .elementAtOrNull(rawStatus) ?? 'Pending';
    } else if (rawStatus != null) {
      statusStr = rawStatus.toString();
    }

    // paymentStatus
    String payStr = '';
    final rawPay = json['paymentStatus'];
    if (rawPay is int) {
      payStr = ['Pending','Confirmed','Failed'].elementAtOrNull(rawPay) ?? '';
    } else if (rawPay != null) {
      payStr = rawPay.toString();
    }

    // ✅ date — ممكن يجي من 'date' أو من 'startTime' كـ datetime string
    String dateStr = '';
    final rawDate = json['date'] ?? json['appointmentDate'] ?? json['AppointmentDate'];
    if (rawDate != null) {
      final s = rawDate.toString();
      dateStr = s.contains('T') ? s.split('T').first : s;
    } else {
      final rawStart = json['startTime'] ?? json['StartTime'];
      if (rawStart is String && rawStart.contains('T')) {
        dateStr = rawStart.split('T').first;
      }
    }

    // ✅ startTime / endTime — ممكن يجي string datetime أو map
    Map<String, dynamic> startTimeMap = {};
    Map<String, dynamic> endTimeMap   = {};

    final rawStart = json['startTime'] ?? json['StartTime'];
    final rawEnd   = json['endTime']   ?? json['EndTime'];

    startTimeMap = _parseTimeField(rawStart);
    endTimeMap   = _parseTimeField(rawEnd);

    debugPrint('PatientAppt ✅ id=$id | date=$dateStr | status=$statusStr');

    return PatientAppointmentModel(
      id:            id,
      date:          dateStr,
      startTime:     startTimeMap,
      endTime:       endTimeMap,
      status:        statusStr,
      type:          typeStr,
      paymentStatus: payStr,
      doctorName:    json['doctorName']?.toString() ?? '',
    );
  }

  static Map<String, dynamic> _parseTimeField(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.contains('T')) {
      final parts = raw.split('T').last.split(':');
      return {
        'hour':   int.tryParse(parts[0]) ?? 0,
        'minute': int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      };
    }
    return {};
  }

  String get startTimeLabel {
    final h = startTime['hour']   ?? 0;
    final m = startTime['minute'] ?? 0;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  String get endTimeLabel {
    final h = endTime['hour']   ?? 0;
    final m = endTime['minute'] ?? 0;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}

// ── Patient Report ──────────────────────────────────────────────
class PatientReportModel {
  final String? aiReportOutput;
  final String? img;
  final String? doctorNote;
  final String  createdAt;
  final String  doctorName;
  final String  doctorSpecialization;

  const PatientReportModel({
    this.aiReportOutput,
    this.img,
    this.doctorNote,
    required this.createdAt,
    required this.doctorName,
    required this.doctorSpecialization,
  });

  factory PatientReportModel.fromJson(Map<String, dynamic> json) =>
      PatientReportModel(
        aiReportOutput:       json['aiReportOutput']?.toString(),
        img:                  json['img']?.toString(),
        doctorNote:           json['doctorNote']?.toString(),
        createdAt:            json['createdAt']?.toString() ?? '',
        doctorName:           json['doctorName']?.toString() ?? '',
        doctorSpecialization: (json['doctorSpeclization'] ?? json['doctorSpecialization'])?.toString() ?? '',
      );
}

// ── Patient Prescription (list item) ───────────────────────────
class PatientPrescriptionModel {
  final String id;
  final String diagnosis;
  final String createdAt;
  final String doctorName;

  const PatientPrescriptionModel({
    required this.id,
    required this.diagnosis,
    required this.createdAt,
    required this.doctorName,
  });

  factory PatientPrescriptionModel.fromJson(Map<String, dynamic> json) =>
      PatientPrescriptionModel(
        id:         json['id']?.toString()        ?? '',
        diagnosis:  json['diagnosis']?.toString() ?? '',
        createdAt:  (json['craetedAt'] ?? json['createdAt'])?.toString() ?? '',
        doctorName: json['doctorName']?.toString() ?? '',
      );
}

// ── Full Prescription Details ───────────────────────────────────
class FullPrescriptionModel {
  final String prescriptionId;
  final String diagnosis;
  final String createdAt;
  final String doctorName;
  final String patientName;
  final List<MedicineModel> medicines;

  const FullPrescriptionModel({
    required this.prescriptionId,
    required this.diagnosis,
    required this.createdAt,
    required this.doctorName,
    required this.patientName,
    required this.medicines,
  });

  factory FullPrescriptionModel.fromJson(Map<String, dynamic> json) =>
      FullPrescriptionModel(
        prescriptionId: json['prescriptionId']?.toString() ?? '',
        diagnosis:      json['diagnosis']?.toString()      ?? '',
        createdAt:      json['createdAt']?.toString()      ?? '',
        doctorName:     json['doctorName']?.toString()     ?? '',
        patientName:    json['patientName']?.toString()    ?? '',
        medicines: (json['medicines'] as List? ?? [])
            .map((e) => MedicineModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class MedicineModel {
  final String drugName;
  final String dosage;

  const MedicineModel({required this.drugName, required this.dosage});

  factory MedicineModel.fromJson(Map<String, dynamic> json) => MedicineModel(
    drugName: json['drugName']?.toString() ?? '',
    dosage:   json['dosage']?.toString()   ?? '',
  );
}

// ── Chat Message ────────────────────────────────────────────────
class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final String sentAt;
  final bool   isRead;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.sentAt,
    required this.isRead,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id:         json['id']?.toString()         ?? '',
        senderId:   json['senderId']?.toString()   ?? '',
        senderName: json['senderName']?.toString() ?? '',
        content:    json['content']?.toString()    ?? '',
        sentAt:     json['sentAt']?.toString()     ?? '',
        isRead:     json['isRead'] as bool?        ?? false,
      );
}

// ══════════════════════════════════════════════════════════════════
// GOVERNORATE → CITIES
// ══════════════════════════════════════════════════════════════════
class GovernorateCities {
  static const Map<String, List<String>> data = {
    '1':  ['القاهرة','مدينة نصر','حلوان','مصر الجديدة','شبرا','المعادي','عين شمس','المطرية','الزيتون','التجمع الخامس','الرحاب','مدينتي','القاهرة الجديدة','السلام','المرج','بدر','الأميرية','الوايلي','روض الفرج','شبرا مصر','الزاوية الحمراء','الخليفة','الدرب الأحمر','Cairo','Helwan','Nasr City','Heliopolis','Shubra','Maadi','Ain Shams','New Cairo','Badr','El Salam','El Marg'],
    '2':  ['الجيزة','الهرم','6 أكتوبر','الشيخ زايد','العمرانية','فيصل','بولاق الدكرور','الدقي','المهندسين','الوراق','كرداسة','أبو النمرس','الحوامدية','البدرشين','العياط','أطفيح','الصف','المنيب','إمبابة','أوسيم','كفر غطاطي','منشأة القناطر','Giza','6th of October','Sheikh Zayed','Haram','Dokki','Mohandessin','Imbaba','Bulaq El Dakrour'],
    '3':  ['الإسكندرية','سيدي جابر','المنتزه','العجمي','محرم بك','باب شرق','العامرية','برج العرب','المعموره','الرمل','لوران','كليوباترا','سيدي بشر','أبو قير','الدخيلة','الورديان','المكس','Alexandria','Sidi Gaber','Montaza','Agami','Sporting','Smouha','Miami','Borg El Arab'],
    '4':  ['القليوبية','بنها','قليوب','شبرا الخيمة','القناطر الخيرية','طوخ','الخانكة','كفر شكر','الخصوص','أبو زعبل','قها','العبور','بياض العرب','Qalyubia','Banha','Qalyub','Shubra El Kheima','El Qanater','Obour','Khanka'],
    '5':  ['البحيرة','دمنهور','كفر الدوار','رشيد','إيتاي البارود','أبو حمص','الدلنجات','شبراخيت','أبو المطامير','المحمودية','الرحمانية','حوش عيسى','كوم حمادة','بدر','وادي النطرون','النوبارية','أبو النجا','البرلس','Beheira','Damanhour','Kafr El Dawwar','Rashid','Itay El Barud','Abu Hummus','Mahmoudiya'],
    '6':  ['الغربية','طنطا','المحلة الكبرى','زفتى','السنطة','قطور','بسيون','سمنود','كفر الزيات','الباجور','Gharbia','Tanta','El Mahalla El Kubra','Kafr El Zayat','Zefta','Samanoud'],
    '7':  ['المنوفية','شبين الكوم','مينوف','أشمون','السادات','قويسنا','بركة السبع','تلا','الباجور','الشهداء','سرس الليان','بنها','Monufia','Shibin El Kom','Menouf','Ashmoun','Sadat City','Quesna'],
    '8':  ['الشرقية','الزقازيق','العاشر من رمضان','بلبيس','منيا القمح','أبو كبير','الإسماعيلية','فاقوس','ديرب نجم','كفر صقر','أبو حماد','القنايات','صان الحجر','ههيا','أولاد صقر','Sharqia','Zagazig','10th of Ramadan','Belbeis','Minya El Qamh','Abu Kabir','Faqous'],
    '9':  ['كفر الشيخ','دسوق','فوه','بلطيم','المطرية','سيدي سالم','الحامول','الرياض','مطوبس','قلين','برج البرلس','سيدي غازي','Kafr El Sheikh','KafrElSheikh','Desouk','Fowa','Baltim','Mutubis','kfs'],
    '10': ['دمياط','رأس البر','فارسكور','الزرقا','كفر سعد','عزبة البرج','السرو','الروضة','كفر البطيخ','Damietta','Faraskur','Kafr Saad','Ras El Bar'],
    '11': ['الدقهلية','المنصورة','طلخا','ميت غمر','أجا','المنزلة','السنبلاوين','دكرنس','بلقاس','شربين','منية النصر','تمي الأمديد','نبروه','بني عبيد','ميت سلسيل','Dakahlia','Mansoura','Talkha','Mit Ghamr','Dekernes','Sherbin'],
    '12': ['الفيوم','سنورس','إطسا','يوسف الصديق','طامية','أبشواي','الحادقة','الشيخ زايد','إبشواي','Fayoum','Ibsheway','Tamiya','Sinnuris'],
    '13': ['بني سويف','ناصر','إهناسيا','ببا','الفشن','سمسطا','الواسطى','أبو صير','نزلة البحر','BeniSuef','Beni Suef','Beba','El Fashn','Nasser','Ihnasya'],
    '14': ['المنيا','ملوي','سمالوط','بني مزار','مغاغة','أبو قرقاص','العدوة','دير مواس','المنيا الجديدة','أبو هلال','Minya','Mallawi','Samalut','Abu Qurqas','Deir Mawas'],
    '15': ['أسيوط','ديروط','منفلوط','القوصية','أبنوب','أبو تيج','الغنايم','ساحل سليم','البداري','صدفا','أسيوط الجديدة','Assuit','Assiut','Dairut','Manfalut','El Qusiya','Abnoub'],
    '16': ['سوهاج','أخميم','جرجا','دار السلام','المراغة','طما','طهطا','البلينا','المنشاه','ساقلتة','جهينة','Sohag','Akhmim','Tahta','Girga','El Maragha'],
    '17': ['قنا','نجع حمادي','قوص','دشنا','أبو تشت','فرشوط','الوقف','قفط','نقادة','Qena','Nag Hammadi','Dishna','Qift','Qus'],
    '18': ['أسوان','كوم أمبو','إدفو','نصر النوبة','دراو','أبو سمبل','كلابشة','تسعين','Aswan','Kom Ombo','Edfu','Daraw'],
    '19': ['الأقصر','إسنا','أرمنت','الطود','القرنة','البياضية','Luxor','Esna','Armant','El Qurna'],
    '20': ['البحر الأحمر','الغردقة','سفاجا','القصير','مرسى علم','رأس غارب','الشلاتين','RedSea','Hurghada','Ras Gharib','Safaga','El Quseir'],
    '21': ['جنوب سيناء','شرم الشيخ','دهب','طابا','نويبع','سانت كاترين','رأس سدر','أبو رديس','أبو زنيمة','SouthSinai','Sharm El Sheikh','Taba','Dahab','Nuweiba'],
    '22': ['شمال سيناء','العريش','رفح','بئر العبد','الشيخ زويد','نخل','حسنة','NorthSinai','Arish','Rafah','Bir El Abd','Sheikh Zuweid'],
    '23': ['مطروح','مرسى مطروح','سيوة','سيدي براني','الضبعة','السلوم','العلمين','Matrouh','Mersa Matrouh','Siwa','Sidi Barani'],
    '24': ['الوادي الجديد','الخارجة','الداخلة','الفرافرة','بريس','موط','باريس','NewValley','Kharga','Dakhla','Farafra'],
    '25': ['بورسعيد','بورفؤاد','الزهور','الشرق','الغرب','الجنوب','المناخ','PortSaid','Port Said','Port Fouad'],
    '26': ['السويس','الجناين','عتاقة','الأربعين','فيصل','Suez','Ain El Sokhna','El Arbain'],
    '27': ['الإسماعيلية','فايد','القنطرة','أبو صوير','التل الكبير','القنطرة غرب','القصاصين','Ismailia','Fayed','El Qantara'],
    '0':  ['غير محدد','other','test','aaaa','kfs','dfghjhgf'],
  };

  static const Map<String, String> _displayNames = {
    '1':'القاهرة','2':'الجيزة','3':'الإسكندرية','4':'القليوبية',
    '5':'البحيرة','6':'الغربية','7':'المنوفية','8':'الشرقية',
    '9':'كفر الشيخ','10':'دمياط','11':'الدقهلية','12':'الفيوم',
    '13':'بني سويف','14':'المنيا','15':'أسيوط','16':'سوهاج',
    '17':'قنا','18':'أسوان','19':'الأقصر','20':'البحر الأحمر',
    '21':'جنوب سيناء','22':'شمال سيناء','23':'مطروح',
    '24':'الوادي الجديد','25':'بورسعيد','26':'السويس','27':'الإسماعيلية',
  };

  static const Map<String, List<String>> _arabicCities = {
    '1':  ['القاهرة','مدينة نصر','حلوان','مصر الجديدة','شبرا','المعادي','عين شمس','المطرية','الزيتون','التجمع الخامس','الرحاب','مدينتي','القاهرة الجديدة','السلام','المرج','بدر','الأميرية','الوايلي','روض الفرج'],
    '2':  ['الجيزة','الهرم','6 أكتوبر','الشيخ زايد','العمرانية','فيصل','بولاق الدكرور','الدقي','المهندسين','الوراق','كرداسة','أبو النمرس','الحوامدية','البدرشين','العياط','إمبابة','أوسيم'],
    '3':  ['الإسكندرية','سيدي جابر','المنتزه','العجمي','محرم بك','باب شرق','العامرية','برج العرب','المعموره','الرمل','لوران','كليوباترا','سيدي بشر','أبو قير','الدخيلة'],
    '4':  ['القليوبية','بنها','قليوب','شبرا الخيمة','القناطر الخيرية','طوخ','الخانكة','كفر شكر','الخصوص','أبو زعبل','العبور'],
    '5':  ['البحيرة','دمنهور','كفر الدوار','رشيد','إيتاي البارود','أبو حمص','الدلنجات','شبراخيت','أبو المطامير','المحمودية','الرحمانية','حوش عيسى','كوم حمادة','وادي النطرون','النوبارية'],
    '6':  ['الغربية','طنطا','المحلة الكبرى','زفتى','السنطة','قطور','بسيون','سمنود','كفر الزيات'],
    '7':  ['المنوفية','شبين الكوم','مينوف','أشمون','السادات','قويسنا','بركة السبع','تلا','الباجور','الشهداء'],
    '8':  ['الشرقية','الزقازيق','العاشر من رمضان','بلبيس','منيا القمح','أبو كبير','فاقوس','ديرب نجم','كفر صقر','أبو حماد','ههيا'],
    '9':  ['كفر الشيخ','دسوق','فوه','بلطيم','المطرية','سيدي سالم','الحامول','الرياض','مطوبس','قلين'],
    '10': ['دمياط','رأس البر','فارسكور','الزرقا','كفر سعد','عزبة البرج','السرو','الروضة'],
    '11': ['الدقهلية','المنصورة','طلخا','ميت غمر','أجا','المنزلة','السنبلاوين','دكرنس','بلقاس','شربين','نبروه'],
    '12': ['الفيوم','سنورس','إطسا','يوسف الصديق','طامية','أبشواي'],
    '13': ['بني سويف','ناصر','إهناسيا','ببا','الفشن','سمسطا','الواسطى'],
    '14': ['المنيا','ملوي','سمالوط','بني مزار','مغاغة','أبو قرقاص','العدوة','دير مواس'],
    '15': ['أسيوط','ديروط','منفلوط','القوصية','أبنوب','أبو تيج','الغنايم','البداري','صدفا'],
    '16': ['سوهاج','أخميم','جرجا','دار السلام','المراغة','طما','طهطا','البلينا','المنشاه'],
    '17': ['قنا','نجع حمادي','قوص','دشنا','أبو تشت','فرشوط','الوقف','قفط','نقادة'],
    '18': ['أسوان','كوم أمبو','إدفو','نصر النوبة','دراو','أبو سمبل'],
    '19': ['الأقصر','إسنا','أرمنت','الطود','القرنة','البياضية'],
    '20': ['البحر الأحمر','الغردقة','سفاجا','القصير','مرسى علم','رأس غارب','الشلاتين'],
    '21': ['جنوب سيناء','شرم الشيخ','دهب','طابا','نويبع','سانت كاترين','رأس سدر'],
    '22': ['شمال سيناء','العريش','رفح','بئر العبد','الشيخ زويد','نخل'],
    '23': ['مطروح','مرسى مطروح','سيوة','سيدي براني','الضبعة','السلوم','العلمين'],
    '24': ['الوادي الجديد','الخارجة','الداخلة','الفرافرة','بريس','موط'],
    '25': ['بورسعيد','بورفؤاد','الزهور','الشرق','الغرب'],
    '26': ['السويس','الجناين','عتاقة','الأربعين','فيصل'],
    '27': ['الإسماعيلية','فايد','القنطرة','أبو صوير','التل الكبير'],
  };

  static List<String> getAllGovernorates() => _displayNames.values.toList();

  static String getNumericKey(String displayName) =>
      _displayNames.entries.firstWhere(
        (e) => e.value == displayName,
        orElse: () => const MapEntry('0', ''),
      ).key;

  static List<String> getCities(String governorateDisplayName) {
    final num = getNumericKey(governorateDisplayName);
    return _arabicCities[num] ?? _arabicCities[governorateDisplayName] ?? [];
  }

  static List<String> getCitiesByNum(String num) => data[num] ?? [];

  static List<String> getArabicCities(String govNum) =>
      _arabicCities[govNum] ?? [];
}

// ══════════════════════════════════════════════════════════════════
// MEDIX API SERVICE
// ══════════════════════════════════════════════════════════════════
class MedixApiService {
  static const String _baseUrl    = 'https://medix.runasp.net';
  static const String _tokenKey   = 'auth_token';
  static const String _refreshKey = 'refresh_token';
  static const String _roleKey    = 'user_type';

  static const String _fallbackEmail    = 'ahmedtopgy100@gmail.com';
  static const String _fallbackPassword = 'Ahmed@12345';

  static final Dio _dio = Dio(BaseOptions(
    baseUrl:        _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static final Dio _patientDio = Dio(BaseOptions(
    baseUrl:        _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static bool    _initialized        = false;
  static String? _cachedPatientToken;

  static Completer<String?>? _loginCompleter;

  static final Map<String, List<DoctorModel>> _doctorsCache = {};
  static final Map<String, DateTime>          _cacheTime    = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  // ── Initialize ────────────────────────────────────────────────
  static void initialize() {
    if (_initialized) return;
    _initialized = true;

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final hasAuth = options.headers.keys
            .any((k) => k.toLowerCase() == 'authorization');
        if (!hasAuth) {
          final token = await _token();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        return handler.next(options);
      },
      onError: (err, handler) async {
        if (err.response?.statusCode == 401) {
          final ok = await _doRefresh();
          if (ok) {
            final t = await _token();
            final resp = await _dio.request(
              err.requestOptions.path,
              data:            err.requestOptions.data,
              queryParameters: err.requestOptions.queryParameters,
              options: Options(
                method:  err.requestOptions.method,
                headers: {
                  ...Map<String, dynamic>.from(err.requestOptions.headers),
                  'Authorization': 'Bearer $t',
                },
              ),
            );
            return handler.resolve(resp);
          }
        }
        return handler.next(err);
      },
      onResponse: (r, h) => h.next(r),
    ));
  }

  // ══════════════════════════════════════════════════════════════
  // PATIENT TOKEN
  // ══════════════════════════════════════════════════════════════
  static Future<String?> _getPatientToken() async {
    if (_cachedPatientToken != null && _isTokenValid(_cachedPatientToken!)) {
      return _cachedPatientToken;
    }

    final prefs = await SharedPreferences.getInstance();
    final storedRole = prefs.getString(_roleKey)?.toLowerCase() ?? '';
    final authToken  = prefs.getString(_tokenKey);

    debugPrint('🔑 _getPatientToken: storedRole=$storedRole');

    if (authToken != null && authToken.isNotEmpty && _isTokenValid(authToken)) {
      if (storedRole == 'patient') {
        _cachedPatientToken = authToken;
        debugPrint('✅ Using auth_token for patient (role=patient)');
        return authToken;
      }
      final jwtRole = _getRoleFromToken(authToken)?.toLowerCase();
      if (jwtRole == 'patient') {
        _cachedPatientToken = authToken;
        await prefs.setString(_roleKey, 'Patient');
        debugPrint('✅ Using auth_token for patient (jwt role=patient)');
        return authToken;
      }
    }

    final saved = prefs.getString('patient_access_token');
    if (saved != null && saved.isNotEmpty && _isTokenValid(saved)) {
      _cachedPatientToken = saved;
      debugPrint('✅ Using patient_access_token');
      return saved;
    }

    debugPrint('❌ _getPatientToken: no patient token found (storedRole=$storedRole)');
    return null;
  }

  // ✅ FIX 2: _getAnyToken — يجيب أي توكن متاح للعمليات المشتركة
  static Future<String?> _getAnyToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['patient_access_token', _tokenKey, 'access_token', 'doctor_access_token']) {
      final t = prefs.getString(key);
      if (t != null && t.isNotEmpty && _isTokenValid(t)) return t;
    }
    return null;
  }

  static Future<String?> _autoPatientLogin() async {
    try {
      final resp = await _patientDio.post(
        '/api/Authentication/LogIn',
        data: {
          'User.Email':    _fallbackEmail,
          'User.Password': _fallbackPassword,
        },
        options: Options(
          contentType:    Headers.formUrlEncodedContentType,
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final token = resp.data?['accessToken']?.toString();
        if (token != null &&
            token.isNotEmpty &&
            _getRoleFromToken(token)?.toLowerCase() == 'patient') {
          _cachedPatientToken = token;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('patient_access_token', token);
          return token;
        }
      }
    } catch (e) {
      debugPrint('❌ Patient auto-login exception: $e');
    }
    return null;
  }

  static bool _isTokenValid(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = json.decode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map;
      final exp = payload['exp'];
      if (exp == null) return true;
      return DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000)
          .isAfter(DateTime.now().add(const Duration(seconds: 30)));
    } catch (_) {
      return false;
    }
  }

  static String? _getRoleFromToken(String token) {
    try {
      final payload = json.decode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
      ) as Map;
      return (payload['role'] ??
          payload['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
          payload['Role'])?.toString();
    } catch (_) {
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════
  // PATIENT GET HELPER
  // ══════════════════════════════════════════════════════════════
  static Future<Response> _patientGet(
    String path, {
    required String token,
    Map<String, dynamic>? queryParameters,
    Duration sendTimeout    = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 15),
  }) {
    return _patientDio.get(
      path,
      queryParameters: queryParameters,
      options: Options(
        headers: {
          'accept':        'text/plain',
          'Authorization': 'Bearer $token',
        },
        validateStatus: (s) => s != null && s < 600,
        sendTimeout:    sendTimeout,
        receiveTimeout: receiveTimeout,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LOGIN
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final resp = await _dio.post(
        '/api/Authentication/LogIn',
        data: {'User.Email': email, 'User.Password': password},
        options: Options(
          contentType:    Headers.formUrlEncodedContentType,
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data        = resp.data as Map<String, dynamic>;
        final accessToken = data['accessToken']?.toString();
        final refreshTok  = data['refreshToken']?.toString();

        if (accessToken == null || accessToken.isEmpty) {
          return {'success': false, 'message': 'لم يتم إرجاع Token من السيرفر'};
        }

        await _save(_tokenKey, accessToken);
        if (refreshTok != null) await _save(_refreshKey, refreshTok);

        final payload = _decodeJwt(accessToken);
        final role = (
          payload['role'] ??
          payload['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ??
          payload['Role'] ??
          'Patient'
        ).toString();
        await _save(_roleKey, role);

        if (role.toLowerCase() == 'patient') {
          _cachedPatientToken = accessToken;
          await _save('patient_access_token', accessToken);
          await (await SharedPreferences.getInstance()).remove('doctor_access_token');
        } else {
          _cachedPatientToken = null;
          await (await SharedPreferences.getInstance()).remove('patient_access_token');
          await _save('doctor_access_token', accessToken);
        }

        return {
          'success': true,
          'role':    role,
          'message': data['message']?.toString() ?? 'تم تسجيل الدخول بنجاح',
        };
      }

      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    on SocketException         { return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'}; }
    catch (e)                  { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET SPECIALIZATIONS
  // ══════════════════════════════════════════════════════════════
  static Future<List<SpecializationModel>> getSpecializations() async {
    try {
      final resp = await _dio.post(
        '/api/Registeration/GetAllSpecialization',
        options: Options(validateStatus: (s) => s != null && s < 600),
      );
      if (resp.statusCode == 200) {
        final raw  = resp.data;
        final list = raw is List
            ? raw
            : ((raw is Map ? (raw['data'] ?? raw['items'] ?? []) : []) as List);
        return list
            .map((e) => SpecializationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw Exception('فشل جلب التخصصات (${resp.statusCode})');
    } on DioException catch (e) {
      throw Exception(_onDioErr(e)['message']);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR DETAILS
  // ✅ FIX: /api/Admin/GetDoctorDetails هو endpoint أدمن ومش بيرجع
  // price/img بشكل موثوق (وموديل DoctorDetailsModel كان أصلاً ناقص
  // حقول price/consultationFee فحتى لو رجعت من السيرفر كانت تُتجاهل).
  //
  // الحل: نجيب الأساسيات الموثوقة (السعر، الصورة، التقييم، المحافظة،
  // العنوان) من /api/Patient/GetDoctorsBySearch — وهو نفس الـ endpoint
  // المستخدم في صفحة قائمة الدكاترة والمؤكد أنه يرجّع هذه الحقول —
  // ثم ندمجها مع أي حقول إضافية اختيارية (bio, ssn, certificationImg)
  // من Admin endpoint لو نجح الطلب، بدون أي تكرار للنداء لكل دكتور.
  // ══════════════════════════════════════════════════════════════
  static Future<DoctorDetailsModel?> getDoctorDetails(String doctorId) async {
    if (doctorId.isEmpty) return null;

    // 1) المصدر الموثوق للسعر/الصورة/التقييم/الموقع
    final fromSearch = await _findDoctorViaSearch(doctorId);

    // 2) حقول إضافية اختيارية من Admin (لو فشلت، نكمل بدونها بدون التأثير على باقي البيانات)
    Map<String, dynamic>? adminExtra;
    try {
      final token = await _token();
      if (token != null) {
        final resp = await _dio.get(
          '/api/Admin/GetDoctorDetails',
          queryParameters: {'doctorId': doctorId},
          options: Options(
            headers: {
              'accept':        'text/plain',
              'Authorization': 'Bearer $token',
            },
            validateStatus: (s) => s != null && s < 600,
          ),
        );
        if (resp.statusCode == 200 && resp.data != null) {
          final raw = resp.data;
          if (raw is Map<String, dynamic>) adminExtra = raw;
          if (raw is List && raw.isNotEmpty) {
            adminExtra = raw.first as Map<String, dynamic>;
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Admin/GetDoctorDetails (extra fields) failed: $e');
    }

    if (fromSearch == null && adminExtra == null) return null;

    // ✅ دمج: fromSearch هو مصدر الحقيقة للسعر/الصورة/التقييم/الموقع.
    // لو فيه تعارض في نفس المفتاح، fromSearch بيفوز لأنه المصدر الموثوق.
    final merged = <String, dynamic>{
      ...(adminExtra ?? {}),
      ...(fromSearch ?? {}),
    };

    if (merged.isEmpty) return null;
    return DoctorDetailsModel.fromJson(merged);
  }

  // ✅ بحث عن دكتور واحد بمعرفه عبر GetDoctorsBySearch (مرة واحدة فقط،
  // بدون أي تكرار للنداء لكل دكتور — فرق جوهري عن أي حل قديم كان يضرب
  // على endpoint منفصل لكل دكتور).
  static Future<Map<String, dynamic>?> _findDoctorViaSearch(String doctorId) async {
    final patientToken = await _getPatientToken() ?? await _getAnyToken();
    if (patientToken == null) return null;

    // محاولة 1: فلترة مباشرة بمعرف الدكتور لو الباراميتر مدعوم في الـ API
    try {
      final resp = await _patientGet(
        '/api/Patient/GetDoctorsBySearch',
        token: patientToken,
        queryParameters: {'searching.DoctorId': doctorId},
      );
      if (resp.statusCode == 200) {
        final match = _extractDoctorJsonById(resp.data, doctorId);
        if (match != null) return match;
      }
    } catch (e) {
      debugPrint('⚠️ GetDoctorsBySearch by DoctorId failed: $e');
    }

    // محاولة 2 (fallback): جلب كل الدكاترة بدون فلتر تخصص ثم إيجاد
    // المطلوب محلياً بالـ id — مرة واحدة فقط
    try {
      final resp = await _patientGet(
        '/api/Patient/GetDoctorsBySearch',
        token: patientToken,
        queryParameters: const {},
      );
      if (resp.statusCode == 200) {
        return _extractDoctorJsonById(resp.data, doctorId);
      }
    } catch (e) {
      debugPrint('⚠️ GetDoctorsBySearch fallback failed: $e');
    }

    return null;
  }

  static Map<String, dynamic>? _extractDoctorJsonById(dynamic raw, String doctorId) {
    List<dynamic> list = [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      final inner = raw['data'] ?? raw['items'] ?? raw['doctors'];
      if (inner is List) list = inner;
    }
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final id = (item['id'] ?? item['doctorId'] ?? '').toString();
        if (id == doctorId) return item;
      }
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  // GET PATIENT APPOINTMENTS
  // ══════════════════════════════════════════════════════════════
  static Future<List<PatientAppointmentModel>> getPatientAppointments({
    int page = 1,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final candidates = <String>[
        prefs.getString(_tokenKey)              ?? '',
        prefs.getString('patient_access_token') ?? '',
        prefs.getString('access_token')         ?? '',
      ];

      final tokens = candidates.where((t) => t.isNotEmpty).toList();

      debugPrint('📤 getPatientAppointments — ${tokens.length} tokens to try');

      for (final token in tokens) {
        try {
          final resp = await _patientGet(
            '/api/Patient/Appoinments',
            token:           token,
            queryParameters: {'page': page},
          );

          debugPrint('📥 Appoinments [${resp.statusCode}] data=${resp.data.runtimeType}');

          if (resp.statusCode == 200) {
            final list = _parseList(resp.data, PatientAppointmentModel.fromJson);
            debugPrint('✅ ${list.length} appointments | first.id=${list.isNotEmpty ? list.first.id : "none"}');
            return list;
          }
          if (resp.statusCode == 401) {
            debugPrint('⚠️ 401 — trying next token');
            continue;
          }
          debugPrint('⚠️ status=${resp.statusCode} data=${resp.data}');
        } catch (e) {
          debugPrint('⚠️ attempt failed: $e');
          continue;
        }
      }

      debugPrint('❌ getPatientAppointments: all tokens exhausted');
      return [];
    } catch (e) {
      debugPrint('❌ getPatientAppointments exception: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // GET PATIENT REPORTS
  // ══════════════════════════════════════════════════════════════
  static Future<List<PatientReportModel>> getPatientReports({int page = 1}) async {
    try {
      final token = await _getPatientToken();
      if (token == null) return [];
      final resp = await _patientGet('/api/Patient/Reports',
          token: token, queryParameters: {'page': page});
      if (resp.statusCode == 200) return _parseList(resp.data, PatientReportModel.fromJson);
      return [];
    } catch (e) { debugPrint('❌ getPatientReports: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET PATIENT PRESCRIPTIONS
  // ══════════════════════════════════════════════════════════════
  static Future<List<PatientPrescriptionModel>> getPatientPrescriptions({int page = 1}) async {
    try {
      final token = await _getPatientToken();
      if (token == null) return [];
      final resp = await _patientGet('/api/Patient/Presciptions',
          token: token, queryParameters: {'page': page});
      if (resp.statusCode == 200) return _parseList(resp.data, PatientPrescriptionModel.fromJson);
      return [];
    } catch (e) { debugPrint('❌ getPatientPrescriptions: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET FULL PRESCRIPTION
  // ══════════════════════════════════════════════════════════════
  static Future<FullPrescriptionModel?> getFullPrescription(String id) async {
    try {
      final token = await _getPatientToken();
      if (token == null) return null;
      final resp = await _patientGet(
          '/api/Patient/GetFullPrescriptionDetails/$id', token: token);
      if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
        return FullPrescriptionModel.fromJson(resp.data as Map<String, dynamic>);
      }
      return null;
    } catch (e) { debugPrint('❌ getFullPrescription: $e'); return null; }
  }

  // ══════════════════════════════════════════════════════════════
  // BOOK APPOINTMENT
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> bookAppointment({
    required String doctorId,
    required String slotId,
    required String type,
  }) async {
    try {
      final token = await _getPatientToken();
      if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول أولاً'};

      final cleanSlotId = slotId.trim();
      if (cleanSlotId.isEmpty) {
        return {'success': false, 'message': 'لم يتم اختيار موعد صحيح'};
      }

      final typeValue = type.toLowerCase() == 'online' ? 1 : 0;

      debugPrint('📤 BookNow => doctorId=$doctorId | slotId=$cleanSlotId | type=$typeValue');

      final resp = await _patientDio.post(
        '/api/Appointment/BookNow',
        data: {
          'doctorId': doctorId,
          'slotId':   cleanSlotId,
          'type':     typeValue,
        },
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Authorization': 'Bearer $token',
            'Content-Type':  'application/json',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      debugPrint('📥 BookNow response: ${resp.statusCode} | ${resp.data}');

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final keys  = prefs.getKeys()
              .where((k) => k.startsWith('slots_cache_'))
              .toList();
          for (final k in keys) await prefs.remove(k);
          debugPrint('🗑️ Cleared all slot caches after booking');
        } catch (_) {}

        return {'success': true, 'message': 'تم الحجز بنجاح'};
      }

      final errMsg = _extractBookingError(resp.data, resp.statusCode);
      return {'success': false, 'message': errMsg};

    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  static String _extractBookingError(dynamic data, int? status) {
    if (data is Map) {
      if (data['errors'] is Map) {
        final errs = <String>[];
        (data['errors'] as Map).forEach((field, msgs) {
          if (msgs is List) {
            errs.add('$field: ${msgs.join(', ')}');
          } else {
            errs.add('$field: $msgs');
          }
        });
        if (errs.isNotEmpty) return errs.join('\n');
      }
      final msg = data['message'] ?? data['title'] ?? data['Message'];
      if (msg != null) return msg.toString();
    }
    if (data is String && data.isNotEmpty) return data;
    return 'خطأ في الحجز (كود: $status)';
  }

  // ══════════════════════════════════════════════════════════════
  // ✅ FIX 3: CANCEL APPOINTMENT — بيستخدم _getAnyToken
  // PUT /api/Appointment/Cancel/{id}
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> cancelAppointment(String appointmentId) async {
    try {
      // ✅ استخدم أي توكن متاح — مش بس توكن المريض
      final token = await _getAnyToken();
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'يجب تسجيل الدخول أولاً'};
      }

      if (appointmentId.isEmpty) {
        return {'success': false, 'message': 'رقم الموعد غير موجود'};
      }

      debugPrint('📤 Cancel appointmentId=$appointmentId');

      final resp = await _patientDio.put(
        '/api/Appointment/Cancel/$appointmentId',
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      debugPrint('📥 Cancel: ${resp.statusCode} | ${resp.data}');

      if (resp.statusCode == 200) return {'success': true, 'message': 'تم إلغاء الموعد بنجاح'};
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET CONVERSATION MESSAGES
  // ══════════════════════════════════════════════════════════════
  static Future<List<ChatMessageModel>> getConversationMessages({
    required String conversationId, int page = 1,
  }) async {
    try {
      final token = await _getPatientToken();
      if (token == null) return [];
      final resp = await _patientGet(
          '/api/Message/GetConversationMessages',
          token: token,
          queryParameters: {'conversationId': conversationId, 'page': page});
      if (resp.statusCode == 200) return _parseList(resp.data, ChatMessageModel.fromJson);
      return [];
    } catch (e) { debugPrint('❌ getConversationMessages: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // SEARCH DOCTORS
  // ══════════════════════════════════════════════════════════════
  static Future<List<DoctorModel>> searchDoctors({
    required String specializationId,
    String? governorate, String? city, String? name, String? rate, int page = 1,
  }) async {
    final patientToken = await _getPatientToken();
    if (patientToken == null) return [];

    String actualGov = governorate ?? '';
    if (actualGov.isNotEmpty) {
      final govNum = GovernorateCities.getNumericKey(actualGov);
      if (govNum.isNotEmpty && govNum != '0') actualGov = govNum;
    }

    final Map<String, DoctorModel> unique = {};

    if (city != null && city.isNotEmpty) {
      final exact = await _fetchDoctors(
          specializationId: specializationId, governorate: actualGov,
          city: city, name: name, rate: rate, page: page, patientToken: patientToken);
      for (final d in exact) { if (d.id.isNotEmpty) unique[d.id] = d; }
      if (unique.isNotEmpty) return unique.values.toList();
    }

    if (actualGov.isNotEmpty) {
      final arabicCities = GovernorateCities.getArabicCities(actualGov);
      final results = await Future.wait(
        arabicCities.map((c) => _fetchDoctors(
            specializationId: specializationId, governorate: actualGov,
            city: c, name: name, rate: rate, page: page, patientToken: patientToken)),
        eagerError: false,
      );
      for (final list in results) {
        for (final d in list) { if (d.id.isNotEmpty) unique[d.id] = d; }
      }
    }

    return unique.values.toList();
  }

  // ══════════════════════════════════════════════════════════════
  // GET ALL DOCTORS BY SPECIALIZATION
  // ══════════════════════════════════════════════════════════════
  static Future<List<DoctorModel>> getAllDoctorsBySpecialization(
    String specializationId, {
    void Function(List<DoctorModel> partial)? onProgress,
  }) async {
    final cached   = _doctorsCache[specializationId];
    final cachedAt = _cacheTime[specializationId];
    if (cached != null && cachedAt != null &&
        DateTime.now().difference(cachedAt) < _cacheDuration) {
      onProgress?.call(cached);
      return cached;
    }

    final patientToken = await _getPatientToken();
    if (patientToken == null) return [];

    try {
      var resp = await _patientGet(
        '/api/Patient/GetDoctorsBySearch',
        token:           patientToken,
        queryParameters: {'searching.SpecilzationId': specializationId},
      );

      if (resp.statusCode == 401) {
        _cachedPatientToken = null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('patient_access_token');
        final newToken = await _autoPatientLogin();
        if (newToken == null) return [];
        resp = await _patientGet('/api/Patient/GetDoctorsBySearch',
            token: newToken,
            queryParameters: {'searching.SpecilzationId': specializationId});
      }

      if (resp.statusCode != 200) return [];
      final docs = _parseDocList(resp.data);
      if (docs.isNotEmpty) {
        _doctorsCache[specializationId] = docs;
        _cacheTime[specializationId]    = DateTime.now();
      }
      onProgress?.call(docs);
      return docs;
    } catch (e) {
      debugPrint('❌ getAllDoctorsBySpecialization: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // SLOTS CACHE
  // ══════════════════════════════════════════════════════════════
  static Future<void> cacheDoctorSlots(
      String doctorId, List<Map<String, dynamic>> slots) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(slots);
      await prefs.setString('slots_cache_$doctorId', encoded);
      debugPrint('💾 Cached ${slots.length} slots for doctor $doctorId');
    } catch (e) {
      debugPrint('⚠️ cacheDoctorSlots failed: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> _getCachedSlots(
      String doctorId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('slots_cache_$doctorId');
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // GET AVAILABLE SLOTS FOR A SPECIFIC DOCTOR (Patient view)
  // ✅ الـ endpoint الصح: GET /api/Appointment/AvailableSlots?doctorId={id}
  // ورجعلنا: [{ id, day, from, to }] حسب DoctorAvailableTimeDTO
  // ══════════════════════════════════════════════════════════════
  static Future<List<Map<String, dynamic>>> getDoctorAvailableSlotsForPatient({
    required String doctorId,
  }) async {
    if (doctorId.isEmpty) {
      debugPrint('❌ getDoctorAvailableSlotsForPatient: empty doctorId');
      return [];
    }

    final prefs = await SharedPreferences.getInstance();
    debugPrint('📤 getDoctorAvailableSlotsForPatient: doctorId=$doctorId');

    // ✅ جمع كل التوكنات المتاحة وجرب كل واحد
    final tokens = <String>{};
    for (final key in [_tokenKey, 'patient_access_token', 'access_token', 'doctor_access_token']) {
      final t = prefs.getString(key);
      if (t != null && t.isNotEmpty) tokens.add(t);
    }

    // ✅ المحاولة الأولى والأهم: GET /api/Appointment/AvailableSlots?doctorId=
    // هذا هو الـ endpoint الموثق في الـ API docs
    for (final token in tokens) {
      try {
        final resp = await _patientDio.get(
          '/api/Appointment/AvailableSlots',
          queryParameters: {'doctorId': doctorId},
          options: Options(
            headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
            validateStatus: (s) => s != null && s < 600,
          ),
        );
        debugPrint('📥 /api/Appointment/AvailableSlots [${resp.statusCode}] data=${resp.data.runtimeType}');
        if (resp.statusCode == 200) {
          final list = _parseRawList(resp.data);
          debugPrint('✅ Got ${list.length} slots from /api/Appointment/AvailableSlots');
          if (list.isNotEmpty) {
            await cacheDoctorSlots(doctorId, list);
            return list;
          }
          // ✅ لو الـ response فاضي (مفيش slots) — ده مش خطأ، الدكتور مضافش مواعيد
          // رجع قائمة فاضية ولا تجرب endpoints تانية
          return [];
        }
        if (resp.statusCode == 401) continue; // جرب التوكن التالي
      } catch (e) {
        debugPrint('⚠️ /api/Appointment/AvailableSlots attempt failed: $e');
        continue;
      }
    }

    // ✅ fallback: GET /api/Doctor/AvailableSlots (بتوكن الدكتور فقط لو موجود)
    final doctorToken = prefs.getString('doctor_access_token');
    if (doctorToken != null && doctorToken.isNotEmpty) {
      try {
        final resp = await _patientDio.get(
          '/api/Doctor/AvailableSlots',
          options: Options(
            headers: {'accept': 'text/plain', 'Authorization': 'Bearer $doctorToken'},
            validateStatus: (s) => s != null && s < 600,
          ),
        );
        debugPrint('📥 /api/Doctor/AvailableSlots [${resp.statusCode}]');
        if (resp.statusCode == 200) {
          final list = _parseRawList(resp.data);
          if (list.isNotEmpty) {
            await cacheDoctorSlots(doctorId, list);
            debugPrint('✅ Got ${list.length} slots from /api/Doctor/AvailableSlots');
            return list;
          }
        }
      } catch (_) {}
    }

    // ✅ آخر فرصة: cache محفوظ من قبل
    final cached = await _getCachedSlots(doctorId);
    if (cached.isNotEmpty) {
      debugPrint('✅ Loaded ${cached.length} slots from local cache');
      return cached;
    }

    debugPrint('❌ No slots found for doctorId=$doctorId');
    return [];
  }

  // ══════════════════════════════════════════════════════════════
  // DOCTOR TOKEN HELPER
  // ══════════════════════════════════════════════════════════════
  static Future<String?> _getDoctorToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey) ??
           prefs.getString('doctor_access_token') ??
           prefs.getString('access_token');
  }

  static Future<Response> _doctorGet(
    String path, {
    Map<String, dynamic>? queryParameters,
    Duration sendTimeout    = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 15),
  }) async {
    final token = await _getDoctorToken();
    return _dio.get(
      path,
      queryParameters: queryParameters,
      options: Options(
        headers: {
          'accept':        'text/plain',
          'Authorization': 'Bearer ${token ?? ''}',
        },
        validateStatus: (s) => s != null && s < 600,
        sendTimeout:    sendTimeout,
        receiveTimeout: receiveTimeout,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR PROFILE
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>?> getDoctorProfile() async {
    try {
      final resp = await _doctorGet('/api/Doctor/Profile');
      if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
        return resp.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) { debugPrint('❌ getDoctorProfile: $e'); return null; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR STATS
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>?> getDoctorStats() async {
    try {
      final resp = await _doctorGet('/api/Doctor/stats');
      if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
        return resp.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) { debugPrint('❌ getDoctorStats: $e'); return null; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR APPOINTMENTS
  // ══════════════════════════════════════════════════════════════
  static Future<List<Map<String, dynamic>>> getDoctorAppointments() async {
    try {
      final resp = await _doctorGet('/api/Doctor/MyAppointments');
      if (resp.statusCode == 200) return _parseRawList(resp.data);
      return [];
    } catch (e) { debugPrint('❌ getDoctorAppointments: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR HISTORY
  // ══════════════════════════════════════════════════════════════
  static Future<List<Map<String, dynamic>>> getDoctorHistory() async {
    try {
      final resp = await _doctorGet('/api/Doctor/history');
      if (resp.statusCode == 200) return _parseRawList(resp.data);
      return [];
    } catch (e) { debugPrint('❌ getDoctorHistory: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET DOCTOR PATIENTS
  // ══════════════════════════════════════════════════════════════
  static Future<List<Map<String, dynamic>>> getDoctorPatients() async {
    try {
      final resp = await _doctorGet('/api/Doctor/MyPatients');
      if (resp.statusCode == 200) return _parseRawList(resp.data);
      return [];
    } catch (e) { debugPrint('❌ getDoctorPatients: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // GET AVAILABLE SLOTS (Doctor's own)
  // ══════════════════════════════════════════════════════════════
  static Future<List<Map<String, dynamic>>> getDoctorAvailableSlots() async {
    try {
      final resp = await _doctorGet('/api/Doctor/AvailableSlots');
      if (resp.statusCode == 200) {
        final list = _parseRawList(resp.data);
        if (list.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final doctorId = prefs.getString('doctor_id') ?? '';
          if (doctorId.isNotEmpty) {
            await cacheDoctorSlots(doctorId, list);
            debugPrint('💾 Cached ${list.length} slots for own doctorId=$doctorId');
          }
          await prefs.setString('slots_cache_last_doctor', jsonEncode(list));
        }
        return list;
      }
      return [];
    } catch (e) { debugPrint('❌ getDoctorAvailableSlots: $e'); return []; }
  }

  // ══════════════════════════════════════════════════════════════
  // ADD AVAILABILITY
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> addDoctorAvailability({
    required String day,
    required String fromTime,
    required String toTime,
  }) async {
    try {
      final token = await _getDoctorToken();
      if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

      final resp = await _dio.post(
        '/api/Doctor/AddAvailability',
        queryParameters: {'Day': day, 'FromTime': fromTime, 'ToTime': toTime},
        options: Options(
          headers: {'accept': 'text/plain', 'Authorization': 'Bearer $token'},
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (resp.statusCode == 200) return {'success': true, 'message': 'تم إضافة الموعد بنجاح'};
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // ✅ FIX 4: UPDATE APPOINTMENT STATUS — بيجرب JSON ثم query params
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> updateAppointmentStatus({
    required String appointmentId,
    required String newStatus,
  }) async {
    try {
      final token = await _getDoctorToken();
      if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

      debugPrint('📤 UpdateStatus: id=$appointmentId | status=$newStatus');

      // محاولة 1: JSON body
      var resp = await _dio.put(
        '/api/Appointment/UpdateStatus',
        data: {'appointmentId': appointmentId, 'newStatus': newStatus},
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      debugPrint('📥 UpdateStatus #1: ${resp.statusCode} | ${resp.data}');

      // ✅ محاولة 2: query params لو JSON فشل
      if (resp.statusCode != 200) {
        resp = await _dio.put(
          '/api/Appointment/UpdateStatus',
          queryParameters: {'appointmentId': appointmentId, 'newStatus': newStatus},
          options: Options(
            headers: {
              'accept':        'text/plain',
              'Authorization': 'Bearer $token',
            },
            validateStatus: (s) => s != null && s < 600,
          ),
        );
        debugPrint('📥 UpdateStatus #2: ${resp.statusCode} | ${resp.data}');
      }

      if (resp.statusCode == 200) return {'success': true, 'message': 'تم تحديث الحالة بنجاح'};
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // CREATE PRESCRIPTION
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> createPrescription({
    required String appointmentId,
    required String patientId,
    required String diagnosis,
    required List<Map<String, String>> medicines,
  }) async {
    try {
      final token = await _getDoctorToken();
      if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

      final resp = await _dio.post(
        '/api/Doctor/CreatePrescription',
        data: {
          'appointmentId': appointmentId,
          'patientId':     patientId,
          'diagnosis':     diagnosis,
          'medicines':     medicines,
        },
        options: Options(
          headers: {
            'accept':        'text/plain',
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (s) => s != null && s < 600,
        ),
      );

      if (resp.statusCode == 200 &&
          (resp.data == true || resp.data.toString() == 'true')) {
        return {'success': true, 'message': 'تم إرسال الروشتة بنجاح'};
      }
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // LOGOUT
  // ══════════════════════════════════════════════════════════════
  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_tokenKey);
    await p.remove(_refreshKey);
    await p.remove(_roleKey);
    await p.remove('patient_access_token');
    await p.remove('doctor_access_token');
    _cachedPatientToken = null;
  }

  // ══════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════
  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<void> _save(String k, String v) async =>
      (await SharedPreferences.getInstance()).setString(k, v);

  static Future<bool> isLoggedIn() async {
    final t = await _token();
    return t != null && t.isNotEmpty;
  }

  static Future<String?> getUserRole() async =>
      (await SharedPreferences.getInstance()).getString(_roleKey);

  static Future<bool> _doRefresh() async {
    try {
      final rt = (await SharedPreferences.getInstance()).getString(_refreshKey);
      if (rt == null || rt.isEmpty) return false;
      final resp = await _dio.post(
        '/api/Authentication/RefreshToken',
        data:    {'refreshToken': rt},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      if ((resp.statusCode == 200 || resp.statusCode == 201) &&
          resp.data['accessToken'] != null) {
        await _save(_tokenKey, resp.data['accessToken'].toString());
        if (resp.data['refreshToken'] != null) {
          await _save(_refreshKey, resp.data['refreshToken'].toString());
        }
        return true;
      }
      return false;
    } catch (_) { return false; }
  }

  static Map<String, dynamic> _decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      return json.decode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
    } catch (_) { return {}; }
  }

  static String _extractMsg(dynamic data, int? status) {
    if (data is Map) {
      final msg = data['message'] ?? data['title'] ?? data['Message'];
      if (msg != null) return msg.toString();
      if (data['errors'] is Map) {
        final errs = <String>[];
        (data['errors'] as Map).forEach((_, v) {
          if (v is List) errs.addAll(v.map((e) => e.toString()));
          else errs.add(v.toString());
        });
        if (errs.isNotEmpty) return errs.join('\n');
      }
    }
    if (data is String && data.isNotEmpty) return data;
    return 'خطأ ($status)';
  }

  static Map<String, dynamic> _onDioErr(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout)
      return {'success': false, 'message': 'انتهت مهلة الاتصال'};
    if (e.type == DioExceptionType.receiveTimeout)
      return {'success': false, 'message': 'انتهت مهلة الاستجابة'};
    if (e.response != null)
      return {'success': false, 'message': _extractMsg(e.response?.data, e.response?.statusCode)};
    return {'success': false, 'message': 'لا يوجد اتصال بالإنترنت'};
  }

  // ── Parse helpers ─────────────────────────────────────────────
  static List<DoctorModel> _parseDocList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw.whereType<Map<String, dynamic>>().map(DoctorModel.fromJson).toList();
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'] ?? raw['items'] ?? raw['doctors'];
      if (inner is List) return inner.whereType<Map<String, dynamic>>().map(DoctorModel.fromJson).toList();
      if (raw.containsKey('id')) return [DoctorModel.fromJson(raw)];
    }
    return [];
  }

  static List<T> _parseList<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    if (raw is List) return raw.whereType<Map<String, dynamic>>().map(fromJson).toList();
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'] ?? raw['items'];
      if (inner is List) return inner.whereType<Map<String, dynamic>>().map(fromJson).toList();
      if (raw.containsKey('id') || raw.containsKey('date') || raw.containsKey('prescriptionId')) {
        return [fromJson(raw)];
      }
    }
    return [];
  }

  static List<Map<String, dynamic>> _parseRawList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw.whereType<Map<String, dynamic>>().toList();
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'] ?? raw['items'];
      if (inner is List) return inner.whereType<Map<String, dynamic>>().toList();
      if (raw.containsKey('id') && raw.containsKey('day')) return [raw];
    }
    return [];
  }

  static Future<List<DoctorModel>> _fetchDoctors({
    required String specializationId, required String governorate,
    required String city, String? name, String? rate,
    int page = 1, required String patientToken,
  }) async {
    try {
      final params = <String, dynamic>{
        'searching.SpecilzationId': specializationId,
        'searching.Governorate':    governorate,
        'searching.City':           city,
        'page':                     page,
        if (name != null && name.isNotEmpty) 'searching.Name': name,
        if (rate != null && rate.isNotEmpty) 'searching.Rate': rate,
      };
      final resp = await _patientGet('/api/Patient/GetDoctorsBySearch',
          token: patientToken, queryParameters: params,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10));
      if (resp.statusCode == 401) { _cachedPatientToken = null; return []; }
      if (resp.statusCode != 200) return [];
      return _parseDocList(resp.data);
    } catch (_) { return []; }
  }

  // ── Register Patient ──────────────────────────────────────────
  static Future<Map<String, dynamic>> registerPatient({
    required String fName, required String mName, required String lName,
    required String ssn, required String userName, required String email,
    required String phoneNumber, required int gender, File? image,
    required String birthDate, required String governorate,
    required String addressInDetails, required String city,
    required String password, required String confirmPassword,
  }) async {
    try {
      final govKey = GovernorateCities.getNumericKey(governorate);
      final form = FormData.fromMap({
        'PatientDTO.FName': fName, 'PatientDTO.MName': mName,
        'PatientDTO.LName': lName, 'PatientDTO.SSN': ssn,
        'PatientDTO.UserName': userName, 'PatientDTO.Email': email,
        'PatientDTO.PhoneNumber': phoneNumber, 'PatientDTO.Gender': gender,
        'PatientDTO.BirthDate': birthDate,
        'PatientDTO.Governorate': (govKey.isNotEmpty && govKey != '0') ? govKey : governorate,
        'PatientDTO.AddressInDetails': addressInDetails, 'PatientDTO.City': city,
        'PatientDTO.Password': password, 'PatientDTO.ConfirmPassword': confirmPassword,
      });
      if (image != null) {
        form.files.add(MapEntry('PatientDTO.Img',
            await MultipartFile.fromFile(image.path, filename: image.path.split('/').last)));
      }
      final resp = await _dio.post('/api/Registeration/RegisterPatient',
          data: form, options: Options(validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return {'success': true, 'message': resp.data?['message']?.toString() ?? 'تم إنشاء الحساب بنجاح'};
      }
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ── Register Doctor ───────────────────────────────────────────
  static Future<Map<String, dynamic>> registerDoctor({
    required String fName, required String mName, required String lName,
    required String ssn, required String userName, required String email,
    required int gender, File? profileImage, required String birthDate,
    required String governorate, required String city, required String addressInDetails,
    required String phone, required String experence, required String degree,
    File? certificationImage, File? credentialsImage,
    required String specializationId, required String password, required String confirmPassword,
  }) async {
    try {
      final govNum = int.tryParse(GovernorateCities.getNumericKey(governorate))
                  ?? int.tryParse(governorate) ?? 0;
      final form = FormData.fromMap({
        'Doctor.FName': fName, 'Doctor.MName': mName, 'Doctor.LName': lName,
        'Doctor.SSN': ssn, 'Doctor.UserName': userName, 'Doctor.Email': email,
        'Doctor.Gender': gender, 'Doctor.BirthDate': birthDate,
        'Doctor.Governorate': govNum, 'Doctor.City': city,
        'Doctor.AddressInDetails': addressInDetails, 'Doctor.Phone': phone,
        'Doctor.Experence': experence, 'Doctor.Degree': degree,
        'Doctor.SpecializationId': specializationId,
        'Doctor.Password': password, 'Doctor.ConfirmPassword': confirmPassword,
      });
      if (profileImage != null) {
        form.files.add(MapEntry('Doctor.Img',
            await MultipartFile.fromFile(profileImage.path, filename: profileImage.path.split('/').last)));
      }
      if (certificationImage != null) {
        form.files.add(MapEntry('Doctor.CertificationImg',
            await MultipartFile.fromFile(certificationImage.path, filename: certificationImage.path.split('/').last)));
      }
      if (credentialsImage != null) {
        form.files.add(MapEntry('Doctor.CrediateImg',
            await MultipartFile.fromFile(credentialsImage.path, filename: credentialsImage.path.split('/').last)));
      }
      final resp = await _dio.post('/api/Registeration/RegisterDoctor',
          data: form, options: Options(validateStatus: (s) => s != null && s < 600));
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return {'success': true, 'message': resp.data?['message']?.toString() ?? 'تم إنشاء الحساب بنجاح'};
      }
      return {'success': false, 'message': _extractMsg(resp.data, resp.statusCode)};
    } on DioException catch (e) { return _onDioErr(e); }
    catch (e) { return {'success': false, 'message': e.toString()}; }
  }

  // ══════════════════════════════════════════════════════════════
  // RATING / COMMENT
  // ══════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> makeDoctorRate({
    required String targetId,
    required String rating,
    required String comment,
  }) async {
    try {
      final formData = dio.FormData.fromMap({
        'Comment': comment,
      });

      final response = await _dio.post(
        '/api/Patient/MakingRate',
        queryParameters: {
          'TargetId': targetId,
          'Rateing': rating,
        },
        data: formData,
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': response.data.toString()};
      }
      return {'success': false, 'message': 'فشل حفظ التقييم'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> makeDoctorComment({
    required String targetId,
    required String comment,
  }) async {
    try {
      final formData = dio.FormData.fromMap({
        'Comment': comment,
      });

      final response = await _dio.post(
        '/api/Patient/MakingComment',
        queryParameters: {
          'TargetId': targetId,
        },
        data: formData,
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': response.data.toString()};
      }
      return {'success': false, 'message': 'فشل حفظ التعليق'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}