// lib/features/admin/models/admin_models.dart

// ─── Doctor Summary (Pending & Confirmed lists) ───
class DoctorSummary {
  final String id;
  final String fullName;
  final String email;
  final String gender;
  final int age;
  final String specialization;

  const DoctorSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.age,
    required this.specialization,
  });

  factory DoctorSummary.fromJson(Map<String, dynamic> json) => DoctorSummary(
        id:             json['id']             ?? '',
        fullName:       json['fullName']       ?? '',
        email:          json['email']          ?? '',
        gender:         json['gender']         ?? '',
        age:            json['age']            ?? 0,
        specialization: json['specialization'] ?? '',
      );
}

// ─── Doctor Details ───
class DoctorDetails {
  final String id;
  final String ssn;
  final String fullName;
  final String userName;
  final String email;
  final String gender;
  final String? img;
  final String bd;
  final int age;
  final String governorate;
  final String address;
  final String city;
  final String? crediateImg;
  final String phone;
  final String experience;
  final String degree;
  final String? certificationImg;
  final String specialization;

  const DoctorDetails({
    required this.id,
    required this.ssn,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    required this.bd,
    required this.age,
    required this.governorate,
    required this.address,
    required this.city,
    this.crediateImg,
    required this.phone,
    required this.experience,
    required this.degree,
    this.certificationImg,
    required this.specialization,
  });

  factory DoctorDetails.fromJson(Map<String, dynamic> json) => DoctorDetails(
        id:              json['id']              ?? '',
        ssn:             json['ssn']             ?? '',
        fullName:        json['fullName']        ?? '',
        userName:        json['userName']        ?? '',
        email:           json['email']           ?? '',
        gender:          json['gender']          ?? '',
        img:             json['img'],
        bd:              json['bd']              ?? '',
        age:             json['age']             ?? 0,
        governorate:     json['governorate']     ?? '',
        address:         json['address']         ?? '',
        city:            json['city']            ?? '',
        crediateImg:     json['crediateImg'],
        phone:           json['phone']           ?? '',
        experience:      json['experence']       ?? '',
        degree:          json['degree']          ?? '',
        certificationImg: json['certificationImg'],
        specialization:  json['specialization']  ?? '',
      );
}

// ─── Nurse Summary ───
class NurseSummary {
  final String id;
  final String fullName;
  final String email;
  final String gender;
  final int age;

  const NurseSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.age,
  });

  factory NurseSummary.fromJson(Map<String, dynamic> json) => NurseSummary(
        id:       json['id']       ?? '',
        fullName: json['fullName'] ?? '',
        email:    json['email']    ?? '',
        gender:   json['gender']   ?? '',
        age:      json['age']      ?? 0,
      );
}

// ─── Nurse Details ───
class NurseDetails {
  final String id;
  final String ssn;
  final String fullName;
  final String userName;
  final String email;
  final String gender;
  final String? img;
  final String bd;
  final int age;
  final String governorate;
  final String address;
  final String city;
  final String? crediateImg;
  final String phone;
  final String experience;
  final String degree;
  final String? certificationImg;

  const NurseDetails({
    required this.id,
    required this.ssn,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.gender,
    this.img,
    required this.bd,
    required this.age,
    required this.governorate,
    required this.address,
    required this.city,
    this.crediateImg,
    required this.phone,
    required this.experience,
    required this.degree,
    this.certificationImg,
  });

  factory NurseDetails.fromJson(Map<String, dynamic> json) => NurseDetails(
        id:              json['id']          ?? '',
        ssn:             json['ssn']         ?? '',
        fullName:        json['fullName']    ?? '',
        userName:        json['userName']    ?? '',
        email:           json['email']       ?? '',
        gender:          json['gender']      ?? '',
        img:             json['img'],
        bd:              json['bd']          ?? '',
        age:             json['age']         ?? 0,
        governorate:     json['governorate'] ?? '',
        address:         json['address']     ?? '',
        city:            json['city']        ?? '',
        crediateImg:     json['crediateImg'],
        phone:           json['phone']       ?? '',
        experience:      json['experence']   ?? '',
        degree:          json['degree']      ?? '',
        certificationImg: json['certificationImg'],
      );
}

// ─── Pharmacy Summary ───
class PharmacySummary {
  final String id;
  final String name;
  final String governorate;
  final String city;
  final String status;
  final String? realImg;

  const PharmacySummary({
    required this.id,
    required this.name,
    required this.governorate,
    required this.city,
    required this.status,
    this.realImg,
  });

  factory PharmacySummary.fromJson(Map<String, dynamic> json) => PharmacySummary(
        id:          json['id']          ?? '',
        name:        json['name']        ?? '',
        governorate: json['governorate'] ?? '',
        city:        json['city']        ?? '',
        status:      json['status']      ?? '',
        realImg:     json['realImg'],
      );
}

// ─── Pharmacy Details ───
class PharmacyDetails {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String governorate;
  final String city;
  final String status;
  final String? realImg;
  final String pharmacyLicense;
  final String gender;
  final String bd;

  const PharmacyDetails({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.governorate,
    required this.city,
    required this.status,
    this.realImg,
    required this.pharmacyLicense,
    required this.gender,
    required this.bd,
  });

  factory PharmacyDetails.fromJson(Map<String, dynamic> json) => PharmacyDetails(
        id:              json['id']              ?? '',
        name:            json['name']            ?? '',
        address:         json['address']         ?? '',
        phone:           json['phone']           ?? '',
        governorate:     json['governorate']     ?? '',
        city:            json['city']            ?? '',
        status:          json['status']          ?? '',
        realImg:         json['realImg'],
        pharmacyLicense: json['pharmacyLicense'] ?? '',
        gender:          json['gender']          ?? '',
        bd:              json['bd']              ?? '',
      );
}