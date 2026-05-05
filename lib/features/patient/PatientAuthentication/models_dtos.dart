// ============================================
// DTOs Models للـ API Integration
// ============================================

/// DTO لتسجيل الدخول
class UserLoginDTO {
  final String email;
  final String password;

  UserLoginDTO({
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
  return {
    'User.Email': email,  
    'User.Password': password,
  };
}

  factory UserLoginDTO.fromJson(Map<String, dynamic> json) {
    return UserLoginDTO(
      email: json['Email'] ?? '',
      password: json['Password'] ?? '',
    );
  }
}

/// DTO لتسجيل المريض
class RegisterPatientDTO {
  final String fName;
  final String mName;
  final String lName;
  final String ssn;
  final String userName;
  final String email;
  final int gender; // 0 = Male, 1 = Female (حسب GenderEnum في الباك)
  final String? imgPath; // مسار الصورة المحلي
  final String birthDate; // تاريخ بصيغة "yyyy-MM-dd"
  final int governorate; // حسب Governorate Enum في الباك
  final String addressInDetails;
  final String city;
  final String password;
  final String confirmPassword;

  RegisterPatientDTO({
    required this.fName,
    required this.mName,
    required this.lName,
    required this.ssn,
    required this.userName,
    required this.email,
    required this.gender,
    this.imgPath,
    required this.birthDate,
    required this.governorate,
    required this.addressInDetails,
    required this.city,
    required this.password,
    required this.confirmPassword,
  });

  Map<String, dynamic> toJson() {
    return {
      'FName': fName,
      'MName': mName,
      'LName': lName,
      'SSN': ssn,
      'UserName': userName,
      'Email': email,
      'Gender': gender,
      'BirthDate': birthDate,
      'Governorate': governorate,
      'AddressInDetails': addressInDetails,
      'City': city,
      'Password': password,
      'ConfirmPassword': confirmPassword,
    };
  }

  factory RegisterPatientDTO.fromJson(Map<String, dynamic> json) {
    return RegisterPatientDTO(
      fName: json['FName'] ?? '',
      mName: json['MName'] ?? '',
      lName: json['LName'] ?? '',
      ssn: json['SSN'] ?? '',
      userName: json['UserName'] ?? '',
      email: json['Email'] ?? '',
      gender: json['Gender'] ?? 0,
      imgPath: json['ImgPath'],
      birthDate: json['BirthDate'] ?? '',
      governorate: json['Governorate'] ?? 0,
      addressInDetails: json['AddressInDetails'] ?? '',
      city: json['City'] ?? '',
      password: json['Password'] ?? '',
      confirmPassword: json['ConfirmPassword'] ?? '',
    );
  }
}

/// Enum للجنس (يطابق GenderEnum في الباك)
enum Gender {
  male,   // 0
  female, // 1
}

/// Extension للحصول على قيمة الـ Enum
extension GenderExtension on Gender {
  int get value {
    switch (this) {
      case Gender.male:
        return 0;
      case Gender.female:
        return 1;
    }
  }

  String get displayName {
    switch (this) {
      case Gender.male:
        return 'ذكر';
      case Gender.female:
        return 'أنثى';
    }
  }
}

/// Enum للمحافظات (يطابق Governorate Enum في الباك)
/// ⚠️ ملاحظة: هتحتاج تطلب من الباك اند القيم الدقيقة للـ Governorate Enum
/// دي قيم افتراضية - لازم تعدلها حسب الباك
enum GovernorateEnum {
  cairo,          // 0
  alexandria,     // 1
  giza,           // 2
  ismailia,       // 3
  portSaid,       // 4
  suez,           // 5
  dakahlia,       // 6
  sharqia,        // 7
  qalyubia,       // 8
  kafrElSheikh,   // 9
  gharbia,        // 10
  menoufia,       // 11
  beheira,        // 12
  damietta,       // 13
  fayoum,         // 14
  beniSuef,       // 15
  minya,          // 16
  asyut,          // 17
  sohag,          // 18
  qena,           // 19
  luxor,          // 20
  aswan,          // 21
  redSea,         // 22
  newValley,      // 23
  matrouh,        // 24
  northSinai,     // 25
  southSinai,     // 26
}

/// Extension للحصول على قيمة وعرض المحافظة
extension GovernorateExtension on GovernorateEnum {
  int get value => index;

  String get displayName {
    switch (this) {
      case GovernorateEnum.cairo:
        return 'القاهرة';
      case GovernorateEnum.alexandria:
        return 'الإسكندرية';
      case GovernorateEnum.giza:
        return 'الجيزة';
      case GovernorateEnum.ismailia:
        return 'الإسماعيلية';
      case GovernorateEnum.portSaid:
        return 'بورسعيد';
      case GovernorateEnum.suez:
        return 'السويس';
      case GovernorateEnum.dakahlia:
        return 'الدقهلية';
      case GovernorateEnum.sharqia:
        return 'الشرقية';
      case GovernorateEnum.qalyubia:
        return 'القليوبية';
      case GovernorateEnum.kafrElSheikh:
        return 'كفر الشيخ';
      case GovernorateEnum.gharbia:
        return 'الغربية';
      case GovernorateEnum.menoufia:
        return 'المنوفية';
      case GovernorateEnum.beheira:
        return 'البحيرة';
      case GovernorateEnum.damietta:
        return 'دمياط';
      case GovernorateEnum.fayoum:
        return 'الفيوم';
      case GovernorateEnum.beniSuef:
        return 'بني سويف';
      case GovernorateEnum.minya:
        return 'المنيا';
      case GovernorateEnum.asyut:
        return 'أسيوط';
      case GovernorateEnum.sohag:
        return 'سوهاج';
      case GovernorateEnum.qena:
        return 'قنا';
      case GovernorateEnum.luxor:
        return 'الأقصر';
      case GovernorateEnum.aswan:
        return 'أسوان';
      case GovernorateEnum.redSea:
        return 'البحر الأحمر';
      case GovernorateEnum.newValley:
        return 'الوادي الجديد';
      case GovernorateEnum.matrouh:
        return 'مطروح';
      case GovernorateEnum.northSinai:
        return 'شمال سيناء';
      case GovernorateEnum.southSinai:
        return 'جنوب سيناء';
    }
  }
}

/// Helper class للحصول على قيمة المحافظة من الاسم
class GovernorateHelper {
  static int getValueFromName(String name) {
    final governorateMap = {
      'القاهرة': 0,
      'الإسكندرية': 1,
      'الجيزة': 2,
      'الإسماعيلية': 3,
      'بورسعيد': 4,
      'السويس': 5,
      'الدقهلية': 6,
      'الشرقية': 7,
      'القليوبية': 8,
      'كفر الشيخ': 9,
      'الغربية': 10,
      'المنوفية': 11,
      'البحيرة': 12,
      'دمياط': 13,
      'الفيوم': 14,
      'بني سويف': 15,
      'المنيا': 16,
      'أسيوط': 17,
      'سوهاج': 18,
      'قنا': 19,
      'الأقصر': 20,
      'أسوان': 21,
      'البحر الأحمر': 22,
      'الوادي الجديد': 23,
      'مطروح': 24,
      'شمال سيناء': 25,
      'جنوب سيناء': 26,
    };
    return governorateMap[name] ?? 0;
  }

  static String getNameFromValue(int value) {
    if (value >= 0 && value < GovernorateEnum.values.length) {
      return GovernorateEnum.values[value].displayName;
    }
    return 'القاهرة';
  }

  static List<String> getAllGovernorateNames() {
    return GovernorateEnum.values.map((e) => e.displayName).toList();
  }
}
