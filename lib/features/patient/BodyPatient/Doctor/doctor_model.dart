// lib/features/patient/BodyPatient/Doctor/doctor_model.dart

class DoctorModel {
  final String id;
  final String fullName;
  final String userName;
  final String email;
  final String gender;
  final String? img;
  final int age;
  final String governorate;
  final String city;
  final String address;
  final double rattingAverage;
  final String? bio;
  final String phone;
  final List<String> clinicNumbers; // ✅ API بترجع "clinicNumbers" مش "clincNumbers"
  final String? experience;         // ✅ API بترجع "experience" مش "experence"
  final String? degree;

  DoctorModel({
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
    required this.clinicNumbers,
    this.experience,
    this.degree,
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    return DoctorModel(
      id:             json['id']?.toString() ?? '',
      fullName:       json['fullName']?.toString() ?? '',
      userName:       json['userName']?.toString() ?? '',
      email:          json['email']?.toString() ?? '',
      gender:         json['gender']?.toString() ?? '',
      img:            json['img']?.toString(),
      age:            (json['age'] ?? 0) is int
                          ? json['age']
                          : int.tryParse(json['age'].toString()) ?? 0,
      governorate:    json['governorate']?.toString() ?? '',
      city:           json['city']?.toString() ?? '',
      address:        json['address']?.toString() ?? '',
      rattingAverage: (json['rattingAverage'] as num?)?.toDouble() ?? 0.0,
      bio:            json['bio']?.toString(),
      phone:          json['phone']?.toString() ?? '',
      // ✅ API بترجع "clinicNumbers" — بنتعامل مع الاتنين عشان الأمان
      clinicNumbers: List<String>.from(
        json['clinicNumbers'] ?? json['clincNumbers'] ?? [],
      ),
      // ✅ API بترجع "experience" — بنتعامل مع الاتنين عشان الأمان
      experience: (json['experience'] ?? json['experence'])?.toString(),
      degree:     json['degree']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id':             id,
    'fullName':       fullName,
    'userName':       userName,
    'email':          email,
    'gender':         gender,
    'img':            img,
    'age':            age,
    'governorate':    governorate,
    'city':           city,
    'address':        address,
    'rattingAverage': rattingAverage,
    'bio':            bio,
    'phone':          phone,
    'clinicNumbers':  clinicNumbers,
    'experience':     experience,
    'degree':         degree,
  };
}