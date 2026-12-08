import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart';
import 'package:graduation_project/features/splash/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';                          // ✅ أضيفي
import 'firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// ✅ أضيفي الـ imports دول
import 'package:graduation_project/features/iot/home_page.dart';
import 'package:graduation_project/features/iot/login_page.dart';



final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // دعم اللغة العربية للتواريخ
  await initializeDateFormatting('ar_EG');

  // تهيئة Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // تهيئة الإشعارات
const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

const InitializationSettings initSettings = InitializationSettings(
  android: androidSettings,
);

await notificationsPlugin.initialize(initSettings);

  // تهيئة Medix API
  MedixApiService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        textTheme: GoogleFonts.cairoTextTheme(),
      ),
      home: const SplashScreen(),
      // ✅ إضافة routes
      
    );
  }
}