
class NurseLoginDTO {
  final String email;
  final String password;

  NurseLoginDTO({
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'Email': email,
      'Password': password,
    };
  }
}

class RegisterNurseDTO {
  final String fName;
  final String mName;
  final String lName;
  final String ssn; 
  final String userName;
  final String email;
  final int gender; 
  final String? imgPath;
  final String birthDate; 
  final int governorate;
  final String city;
  final String addressInDetails;
  final String phone;
  final String experence; 
  final String degree; 
  final String? certificationImgPath; 
  final String? crediateImgPath; 
  final double pricePerDay; 
  final String password;
  final String confirmPassword;

  RegisterNurseDTO({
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
    required this.city,
    required this.addressInDetails,
    required this.phone,
    required this.experence,
    required this.degree,
    this.certificationImgPath,
    this.crediateImgPath,
    required this.pricePerDay,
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
      'City': city,
      'AddressInDetails': addressInDetails,
      'Phone': phone,
      'Experence': experence,
      'Degree': degree,
      'PricePerDay': pricePerDay,
      'Password': password,
      'ConfirmPassword': confirmPassword,
    };
  }
}

enum Gender {
  male, 
  female, 
}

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


enum GovernorateEnum {
  cairo,
  alexandria,
  giza,
  ismailia,
  portSaid,
  suez,
  dakahlia,
  sharqia,
  qalyubia,
  kafrElSheikh,
  gharbia,
  menoufia,
  beheira,
  damietta,
  fayoum,
  beniSuef,
  minya,
  asyut,
  sohag,
  qena,
  luxor,
  aswan,
  redSea,
  newValley,
  matrouh,
  northSinai,
  southSinai,
}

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