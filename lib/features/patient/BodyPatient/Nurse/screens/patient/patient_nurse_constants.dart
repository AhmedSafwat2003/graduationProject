// lib/features/patient/BodyPatient/Nurse/screens/nurse/patient_nurse_constants.dart

class PatientNurseConstants {
  // ── التخصصات (نفس enum التسجيل بالظبط) ─────────────────
  static const List<String> specialties = [
    'General', 'Emergency', 'ICU', 'CCU', 'NICU', 'PICU', 'OperatingRoom',
    'RecoveryRoom', 'Surgical', 'Medical', 'Pediatric', 'Neonatal',
    'Obstetric', 'Gynecology', 'Oncology', 'Cardiology', 'Neurology',
    'Orthopedic', 'Dialysis', 'Psychiatric', 'BurnUnit', 'Trauma',
    'HomeHealthcare', 'CommunityHealth', 'InfectionControl', 'Endoscopy',
    'Anesthesia', 'PainManagement', 'HospiceCare', 'Rehabilitation',
    'WoundCare', 'BloodBank', 'Vaccination',
  ];

  static String specialtyLabel(String key) {
    switch (key) {
      case 'General':           return 'عام';
      case 'Emergency':         return 'طوارئ';
      case 'ICU':               return 'عناية مركزة';
      case 'CCU':               return 'عناية قلبية';
      case 'NICU':              return 'عناية مركزة حديثي الولادة';
      case 'PICU':              return 'عناية مركزة أطفال';
      case 'OperatingRoom':     return 'غرفة العمليات';
      case 'RecoveryRoom':      return 'غرفة الإفاقة';
      case 'Surgical':          return 'جراحة';
      case 'Medical':           return 'باطنة';
      case 'Pediatric':         return 'أطفال';
      case 'Neonatal':          return 'حديثي الولادة';
      case 'Obstetric':         return 'توليد';
      case 'Gynecology':        return 'نساء';
      case 'Oncology':          return 'أورام';
      case 'Cardiology':        return 'قلب';
      case 'Neurology':         return 'مخ وأعصاب';
      case 'Orthopedic':        return 'عظام';
      case 'Dialysis':          return 'غسيل كلوي';
      case 'Psychiatric':       return 'نفسي';
      case 'BurnUnit':          return 'وحدة حروق';
      case 'Trauma':            return 'إصابات وحوادث';
      case 'HomeHealthcare':    return 'رعاية منزلية';
      case 'CommunityHealth':   return 'صحة مجتمعية';
      case 'InfectionControl':  return 'مكافحة عدوى';
      case 'Endoscopy':         return 'مناظير';
      case 'Anesthesia':        return 'تخدير';
      case 'PainManagement':    return 'إدارة الألم';
      case 'HospiceCare':       return 'رعاية تلطيفية';
      case 'Rehabilitation':    return 'تأهيل';
      case 'WoundCare':         return 'رعاية الجروح';
      case 'BloodBank':         return 'بنك الدم';
      case 'Vaccination':       return 'تطعيمات';
      default:                  return key;
    }
  }

  // ── المحافظات: عربي (للعرض) → إنجليزي (للـ API) ─────────
  static const Map<String, String> governorateMap = {
    'القاهرة': 'Cairo',
    'الإسكندرية': 'Alexandria',
    'الجيزة': 'Giza',
    'الإسماعيلية': 'Ismailia',
    'بورسعيد': 'PortSaid',
    'السويس': 'Suez',
    'الدقهلية': 'Dakahlia',
    'الشرقية': 'Sharqia',
    'القليوبية': 'Qalyubia',
    'كفر الشيخ': 'KafrElSheikh',
    'الغربية': 'Gharbia',
    'المنوفية': 'Monufia',
    'البحيرة': 'Beheira',
    'دمياط': 'Damietta',
    'الفيوم': 'Fayoum',
    'بني سويف': 'BeniSuef',
    'المنيا': 'Minya',
    'أسيوط': 'Assiut',
    'سوهاج': 'Sohag',
    'قنا': 'Qena',
    'الأقصر': 'Luxor',
    'أسوان': 'Aswan',
    'البحر الأحمر': 'RedSea',
    'الوادي الجديد': 'NewValley',
    'مطروح': 'Matrouh',
    'شمال سيناء': 'NorthSinai',
    'جنوب سيناء': 'SouthSinai',
  };

  static String governorateLabel(String enValue) {
    for (final entry in governorateMap.entries) {
      if (entry.value == enValue) return entry.key;
    }
    return enValue;
  }

  // ── خريطة المحافظة → مدنها (لمساعدة المستخدم فقط، نص حر يتبعت للـ API) ──
  static const Map<String, List<String>> governorateCities = {
    'القاهرة': ['مدينة نصر', 'هليوبوليس', 'المعادي', 'مصر الجديدة', 'شبرا', 'عين شمس', 'حلوان', 'المطرية', 'التجمع الخامس', 'أكتوبر'],
    'الإسكندرية': ['المنتزه', 'العجمي', 'سيدي بشر', 'كليوباترا', 'العطارين', 'الرمل', 'الدخيلة'],
    'الجيزة': ['الدقي', 'العجوزة', 'المهندسين', 'إمبابة', 'بولاق الدكرور', '6 أكتوبر', 'الشيخ زايد'],
    'الإسماعيلية': ['الإسماعيلية', 'فايد', 'القنطرة', 'أبو صوير'],
    'بورسعيد': ['بورسعيد', 'بور فؤاد', 'الزهور', 'المناخ'],
    'السويس': ['السويس', 'عتاقة', 'الأربعين', 'فيصل'],
    'الدقهلية': ['المنصورة', 'طلخا', 'ميت غمر', 'بلقاس', 'منية النصر'],
    'الشرقية': ['الزقازيق', 'العاشر من رمضان', 'بلبيس', 'منيا القمح', 'أبو حماد'],
    'القليوبية': ['بنها', 'قليوب', 'شبرا الخيمة', 'الخانكة', 'القناطر'],
    'كفر الشيخ': ['كفر الشيخ', 'دسوق', 'فوه', 'بيلا', 'مطوبس', 'بلطيم', 'سيدي سالم'],
    'الغربية': ['طنطا', 'المحلة الكبرى', 'كفر الزيات', 'زفتى', 'السنطة'],
    'المنوفية': ['شبين الكوم', 'منوف', 'أشمون', 'السادات', 'الباجور'],
    'البحيرة': ['دمنهور', 'كفر الدوار', 'أبو حمص', 'رشيد', 'الدلنجات'],
    'دمياط': ['دمياط', 'رأس البر', 'فارسكور', 'الزرقا', 'كفر سعد'],
    'الفيوم': ['الفيوم', 'سنورس', 'إطسا', 'طامية', 'يوسف الصديق'],
    'بني سويف': ['بني سويف', 'الواسطى', 'ناصر', 'إهناسيا', 'ببا'],
    'المنيا': ['المنيا', 'ملوي', 'سمالوط', 'مغاغة', 'أبو قرقاص'],
    'أسيوط': ['أسيوط', 'ديروط', 'منفلوط', 'أبو تيج', 'الغنايم'],
    'سوهاج': ['سوهاج', 'طهطا', 'جرجا', 'أخميم', 'المراغة'],
    'قنا': ['قنا', 'نجع حمادي', 'دشنا', 'أبو تشت', 'قوص'],
    'الأقصر': ['الأقصر', 'إسنا', 'أرمنت', 'الطود'],
    'أسوان': ['أسوان', 'كوم أمبو', 'إدفو', 'نصر النوبة'],
    'البحر الأحمر': ['الغردقة', 'سفاجا', 'القصير', 'مرسى علم', 'رأس غارب'],
    'الوادي الجديد': ['الخارجة', 'الداخلة', 'الفرافرة', 'بلاط'],
    'مطروح': ['مرسى مطروح', 'سيوة', 'الضبعة', 'السلوم'],
    'شمال سيناء': ['العريش', 'الشيخ زويد', 'رفح', 'بئر العبد'],
    'جنوب سيناء': ['شرم الشيخ', 'دهب', 'طابا', 'أبو رديس', 'نويبع'],
  };

  // ── التقييم: One..Five ↔ نجوم ─────────────────────────
  static const List<String> ratingWords = ['One', 'Two', 'Three', 'Four', 'Five'];

  static String ratingWordFromStars(int stars) {
    if (stars < 1) stars = 1;
    if (stars > 5) stars = 5;
    return ratingWords[stars - 1];
  }

  static int starsFromRatingWord(String word) {
    final i = ratingWords.indexOf(word);
    return i == -1 ? 0 : i + 1;
  }
}