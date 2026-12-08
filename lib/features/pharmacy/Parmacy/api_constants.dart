import 'package:shared_preferences/shared_preferences.dart';

class ApiConstants {
  static const String baseUrl = 'https://medix.runasp.net/api';
  
  static Future<String> getToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
     return prefs.getString('token') ?? '';
  }
}