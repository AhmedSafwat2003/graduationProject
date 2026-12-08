import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:graduation_project/features/patient/PatientAuthentication/login_patient_api_service.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/booking_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/doctor_profile_page.dart';
import 'package:graduation_project/features/patient/BodyPatient/Doctor/medix_api_service.dart'
    show MedixApiService, DoctorModel;

// ═══════════════════════════════════════════════════════════════
//  CONSTANTS
// ═══════════════════════════════════════════════════════════════
const _kBlue     = Color(0xFF0165FB);
const _kBlueDark = Color(0xFF0046B8);
const _kSurface  = Color(0xFFF4F8FF);
const _kCard     = Colors.white;
const _kBase     = 'https://medix.runasp.net';

// ═══════════════════════════════════════════════════════════════
//  SPECIALIZATION IDs
// ═══════════════════════════════════════════════════════════════
const _kSpecializations = {
  'أمراض القلب':      '15d56894-3b53-4b54-b6f5-2d8577f78604',
  'الأسنان':          '1cc3eac8-39c7-4910-adac-e72cec1a7a00',
  'الجراحة':          '24fae4f1-104f-43ac-ac98-da83263a94f6',
  'أنف وأذن وحنجرة': '4e5893a8-ec3c-4d70-8e7d-dbf5f183d85a',
  'العظام':           '4e88e0fd-d8f8-4b4c-bc00-dfd2565d0223',
  'العلاج الطبيعي':  '51906262-ef2f-493d-a4bd-3a1cfd0d2b7d8',
  'نساء وتوليد':      '6260cf3b-3548-49df-affe-d10489d44240',
  'المخ والأعصاب':   '6d772097-df76-422f-ba68-c9dd55138229',
  'الباطنة':          '715951cd-3eec-4993-9fce-eb842c50acc3',
  'العيون':           '772c1eed-ed31-4241-9d88-b0ebf6930312',
  'أطفال':            '872b2796-b8ec-4e25-82eb-f00e0887aa2a',
  'الجلدية':          'bceb250b-9b22-43b3-9a30-52d48511ddd1',
};

// ═══════════════════════════════════════════════════════════════
//  HAVERSINE
// ═══════════════════════════════════════════════════════════════
double _haversine(double lat1, double lon1, double lat2, double lon2) {
  const r    = 6371.0;
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a    = sin(dLat / 2) * sin(dLat / 2) +
      cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) *
          sin(dLon / 2) * sin(dLon / 2);
  return r * 2 * atan2(sqrt(a), sqrt(1 - a));
}
double _deg2rad(double d) => d * pi / 180;

// ═══════════════════════════════════════════════════════════════
//  MODELS
// ═══════════════════════════════════════════════════════════════
class NearbyDoctor {
  final String       id;
  final String       fullName;
  final String?      img;
  final String       city;
  final String       governorate;
  final String       address;
  final double       rattingAverage;
  final num          price;
  final String?      degree;
  final String?      experience;
  final List<String> clinicNumbers;
  final String       phone;
  final double       latitude;
  final double       longitude;
  double?            distanceKm;

  NearbyDoctor({
    required this.id,
    required this.fullName,
    this.img,
    required this.city,
    required this.governorate,
    required this.address,
    required this.rattingAverage,
    required this.price,
    this.degree,
    this.experience,
    required this.clinicNumbers,
    required this.phone,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
  });

  factory NearbyDoctor.fromJson(Map<String, dynamic> j) => NearbyDoctor(
        id:            (j['id'] ?? '').toString(),
        fullName:      (j['fullName'] ?? '').toString().replaceAll('_', ' '),
        img:           j['img']?.toString(),
        city:          (j['city'] ?? '').toString(),
        governorate:   (j['governorate'] ?? '').toString(),
        address:       (j['address'] ?? '').toString(),
        rattingAverage:(j['rattingAverage'] as num?)?.toDouble() ?? 0.0,
        price:         (j['price'] as num?) ?? 0,
        degree:        j['degree']?.toString(),
        experience:    (j['experience'] ?? j['experence'])?.toString(),
        clinicNumbers: List<String>.from(j['clinicNumbers'] ?? j['clincNumbers'] ?? []),
        phone:         (j['phone'] ?? '').toString(),
        latitude:      (j['latitude']  as num?)?.toDouble() ?? 0.0,
        longitude:     (j['longitude'] as num?)?.toDouble() ?? 0.0,
      );

  DoctorModel toMedixDoctorModel() => DoctorModel.fromJson({
        'id':             id,
        'fullName':       fullName,
        'userName':       '',
        'email':          '',
        'gender':         '',
        'img':            img,
        'age':            0,
        'governorate':    governorate,
        'city':           city,
        'address':        address,
        'rattingAverage': rattingAverage,
        'bio':            null,
        'phone':          phone,
        'clincNumbers':   clinicNumbers,
        'experence':      experience,
        'degree':         degree,
        'price':          price,
        'consultationFee':price,
        'latitude':       latitude,
        'longitude':      longitude,
      });
}

class NearbyPharmacy {
  final String id;
  final String name;
  final String imageUrl;
  final String address;
  final String city;
  final String phone;
  final double distance;
  final double rate;

  NearbyPharmacy({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.address,
    required this.city,
    required this.phone,
    required this.distance,
    required this.rate,
  });

  factory NearbyPharmacy.fromJson(Map<String, dynamic> j) => NearbyPharmacy(
        id:       (j['pharmacyId'] ?? j['id'] ?? '').toString(),
        name:     (j['pharmacyName'] ?? j['name'] ?? '').toString(),
        imageUrl: (j['pharmacyImage'] ?? j['imageUrl'] ?? j['image'] ?? '').toString(),
        address:  (j['address'] ?? '').toString(),
        city:     (j['city'] ?? '').toString(),
        phone:    (j['phone'] ?? '').toString(),
        distance: (j['distance'] ?? 0).toDouble(),
        rate:     (j['rate'] ?? j['rating'] ?? 0).toDouble(),
      );
}

// ═══════════════════════════════════════════════════════════════
//  CHAT API SERVICE  (wraps /api/Chat/* endpoints)
// ═══════════════════════════════════════════════════════════════
class _ChatApi {
  static Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['auth_token', 'patient_access_token', 'access_token', 'token']) {
      final t = p.getString(k);
      if (t != null && t.isNotEmpty) return t;
    }
    return null;
  }

  static Dio _dio() => Dio(BaseOptions(
        baseUrl:        _kBase,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        validateStatus: (s) => s != null && s < 600,
      ));

  static Future<Map<String, String>> _headers() async {
    final t = await _token();
    return {
      'Authorization': 'Bearer ${t ?? ''}',
      'Content-Type':  'application/json',
      'accept':        '*/*',
    };
  }

  /// POST /api/Chat/conversation/{userId2}  → conversationId
  static Future<String?> getOrCreateConversation(String userId2) async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.post(
        '/api/Chat/conversation/$userId2',
        options: Options(headers: h),
      );
      if (res.statusCode == 200) {
        return (res.data['conversationId'] ?? '').toString();
      }
      return null;
    } catch (_) { return null; }
  }

  /// GET /api/Chat/conversations
  static Future<List<Map<String, dynamic>>> getConversations() async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.get('/api/Chat/conversations', options: Options(headers: h));
      if (res.statusCode == 200 && res.data is List) {
        return List<Map<String, dynamic>>.from(res.data);
      }
      return [];
    } catch (_) { return []; }
  }

  /// GET /api/Chat/conversation/{conversationId}/messages
  static Future<List<Map<String, dynamic>>> getMessages(String convId, {int page = 1}) async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.get(
        '/api/Chat/conversation/$convId/messages',
        queryParameters: {'pageNumber': page, 'pageSize': 50},
        options: Options(headers: h),
      );
      if (res.statusCode == 200) {
        final data = res.data;
        if (data is Map && data['messages'] is List) {
          return List<Map<String, dynamic>>.from(data['messages']);
        }
        if (data is List) return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (_) { return []; }
  }

  /// POST /api/Chat/conversation/{conversationId}/message
  static Future<Map<String, dynamic>?> sendText(String convId, String text) async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.post(
        '/api/Chat/conversation/$convId/message',
        data:    {'text': text},
        options: Options(headers: h),
      );
      if (res.statusCode == 200 && res.data is Map) {
        return Map<String, dynamic>.from(res.data);
      }
      return null;
    } catch (_) { return null; }
  }

  /// POST /api/Chat/conversation/{conversationId}/image
  static Future<Map<String, dynamic>?> sendImage(String convId, File image, {String caption = ''}) async {
    try {
      final h   = await _headers();
      final dio = _dio();
      final form = FormData.fromMap({
        'image':   await MultipartFile.fromFile(image.path,
            filename: image.path.split('/').last),
        if (caption.isNotEmpty) 'caption': caption,
      });
      final res = await dio.post(
        '/api/Chat/conversation/$convId/image',
        data:    form,
        options: Options(headers: {
          'Authorization': h['Authorization']!,
          'accept':        '*/*',
        }),
      );
      if (res.statusCode == 200 && res.data is Map) {
        return Map<String, dynamic>.from(res.data);
      }
      return null;
    } catch (_) { return null; }
  }

  /// POST /api/Chat/conversation/{conversationId}/file
  static Future<Map<String, dynamic>?> sendFile(String convId, File file, {String caption = ''}) async {
    try {
      final h   = await _headers();
      final dio = _dio();
      final form = FormData.fromMap({
        'file':    await MultipartFile.fromFile(file.path,
            filename: file.path.split('/').last),
        if (caption.isNotEmpty) 'caption': caption,
      });
      final res = await dio.post(
        '/api/Chat/conversation/$convId/file',
        data:    form,
        options: Options(headers: {
          'Authorization': h['Authorization']!,
          'accept':        '*/*',
        }),
      );
      if (res.statusCode == 200 && res.data is Map) {
        return Map<String, dynamic>.from(res.data);
      }
      return null;
    } catch (_) { return null; }
  }

  /// POST /api/Chat/conversation/{conversationId}/voice
  static Future<Map<String, dynamic>?> sendVoice(String convId, File voice, String duration) async {
    try {
      final h   = await _headers();
      final dio = _dio();
      final form = FormData.fromMap({
        'voice':    await MultipartFile.fromFile(voice.path,
            filename: voice.path.split('/').last),
        'duration': duration,
      });
      final res = await dio.post(
        '/api/Chat/conversation/$convId/voice',
        data:    form,
        options: Options(headers: {
          'Authorization': h['Authorization']!,
          'accept':        '*/*',
        }),
      );
      if (res.statusCode == 200 && res.data is Map) {
        return Map<String, dynamic>.from(res.data);
      }
      return null;
    } catch (_) { return null; }
  }

  /// DELETE /api/Chat/message/{messageId}
  static Future<bool> deleteMessage(String msgId) async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.delete('/api/Chat/message/$msgId', options: Options(headers: h));
      return res.statusCode == 200;
    } catch (_) { return false; }
  }

  /// PUT /api/Chat/message/{messageId}?newContent=...
  static Future<bool> editMessage(String msgId, String newContent) async {
    try {
      final dio = _dio();
      final h   = await _headers();
      final res = await dio.put(
        '/api/Chat/message/$msgId',
        queryParameters: {'newContent': newContent},
        options: Options(headers: h),
      );
      return res.statusCode == 200;
    } catch (_) { return false; }
  }
}

// ═══════════════════════════════════════════════════════════════
//  NEAREST SERVICES API
// ═══════════════════════════════════════════════════════════════
class NearestServicesApi {
  static Dio _buildDio(String token) => Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        validateStatus: (s) => s != null && s < 600,
      ));

  static Future<List<NearbyPharmacy>> fetchPharmacies({
    required double lat,
    required double lng,
    required double radiusKm,
  }) async {
    try {
      final token = await LoginPatientApiService.getAccessToken() ?? '';
      final res   = await _buildDio(token).get(
        '$_kBase/api/Patient/nearest-pharmacies',
        queryParameters: {'Latitude': lat, 'Longitude': lng, 'Radius': radiusKm},
      );
      if (res.statusCode == 200 && res.data is List) {
        return (res.data as List)
            .map((e) => NearbyPharmacy.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) { return []; }
  }

  static Future<List<NearbyDoctor>> fetchDoctors({
    required double lat,
    required double lng,
    required double radiusKm,
  }) async {
    try {
      final token = await LoginPatientApiService.getAccessToken() ?? '';
      final dio   = _buildDio(token);

      final futures = _kSpecializations.entries.map((entry) async {
        try {
          final res = await dio.get(
            '$_kBase/api/Patient/GetDoctorsBySearch',
            queryParameters: {'searching.SpecilzationId': entry.value},
          );
          if (res.statusCode == 200 && res.data is List) {
            return (res.data as List)
                .whereType<Map<String, dynamic>>()
                .map(NearbyDoctor.fromJson)
                .toList();
          }
          return <NearbyDoctor>[];
        } catch (_) { return <NearbyDoctor>[]; }
      });

      final results = await Future.wait(futures);
      final Map<String, NearbyDoctor> seen = {};
      for (final list in results) {
        for (final doc in list) { seen.putIfAbsent(doc.id, () => doc); }
      }

      final List<NearbyDoctor> nearby = [];
      for (final doc in seen.values) {
        if (doc.latitude == 0.0 && doc.longitude == 0.0) continue;
        final dist = _haversine(lat, lng, doc.latitude, doc.longitude);
        doc.distanceKm = dist;
        if (dist <= radiusKm) nearby.add(doc);
      }
      nearby.sort((a, b) => (a.distanceKm ?? 9999).compareTo(b.distanceKm ?? 9999));
      return nearby;
    } catch (_) { return []; }
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHARED AVATAR WIDGET
// ═══════════════════════════════════════════════════════════════
class _Avatar extends StatelessWidget {
  final String? imgUrl;
  final String  name;
  final double  radius;

  const _Avatar({this.imgUrl, required this.name, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final hasImg = imgUrl != null && imgUrl!.isNotEmpty;
    final parts  = name.trim().split(' ');
    final letters = parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (name.isNotEmpty ? name[0].toUpperCase() : '؟');
    return CircleAvatar(
      radius:          radius,
      backgroundColor: const Color(0xFFE8F0FE),
      child: ClipOval(
        child: hasImg
            ? Image.network(
                imgUrl!,
                width:        radius * 2,
                height:       radius * 2,
                fit:          BoxFit.cover,
                errorBuilder: (_, __, ___) => _Letters(letters: letters, radius: radius),
              )
            : _Letters(letters: letters, radius: radius),
      ),
    );
  }
}

class _Letters extends StatelessWidget {
  final String letters;
  final double radius;
  const _Letters({required this.letters, required this.radius});
  @override
  Widget build(BuildContext context) => SizedBox(
        width:  radius * 2,
        height: radius * 2,
        child: Center(
          child: Text(
            letters,
            style: TextStyle(
                color: _kBlue, fontWeight: FontWeight.bold, fontSize: radius * 0.7),
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  PHARMACY PROFILE PAGE
// ═══════════════════════════════════════════════════════════════
class PharmacyProfilePage extends StatelessWidget {
  final NearbyPharmacy pharmacy;
  const PharmacyProfilePage({super.key, required this.pharmacy});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kSurface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: _kBlueDark,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_kBlueDark, _kBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        _Avatar(imgUrl: pharmacy.imageUrl, name: pharmacy.name, radius: 46),
                        const SizedBox(height: 12),
                        Text(
                          pharmacy.name,
                          style: GoogleFonts.cairo(
                              fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ...List.generate(5, (i) => Icon(
                              i < pharmacy.rate.round()
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: Colors.amber,
                              size: 16,
                            )),
                            const SizedBox(width: 6),
                            Text(
                              pharmacy.rate.toStringAsFixed(1),
                              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _infoCard(context),
                const SizedBox(height: 16),
                _actionButtons(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12)],
      ),
      child: Column(
        children: [
          _infoRow(Icons.location_on_rounded, 'العنوان',
              '${pharmacy.city}${pharmacy.address.isNotEmpty ? " - ${pharmacy.address}" : ""}'),
          const Divider(height: 20),
          _infoRow(Icons.phone_rounded, 'التليفون', pharmacy.phone.isNotEmpty ? pharmacy.phone : 'غير متاح'),
          const Divider(height: 20),
          _infoRow(Icons.alt_route, 'المسافة',
              pharmacy.distance > 0 ? '${pharmacy.distance.toStringAsFixed(1)} كم' : 'غير متاح'),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: _kBlue, size: 18),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500])),
          Text(value,
              style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      ],
    );
  }

  Widget _actionButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _ChatWindow(
                  targetId:   pharmacy.id,
                  targetName: pharmacy.name,
                  targetImg:  pharmacy.imageUrl.isNotEmpty ? pharmacy.imageUrl : null,
                ),
              ),
            ),
            icon:  const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: Text('مراسلة الصيدلية',
                style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  CHAT WINDOW  (identical to patient_chat_list_page _ChatWindow)
// ═══════════════════════════════════════════════════════════════
class _ChatWindow extends StatefulWidget {
  final String  targetId;    // pharmacyId or doctorId (userId2 for the API)
  final String  targetName;
  final String? targetImg;

  const _ChatWindow({
    required this.targetId,
    required this.targetName,
    this.targetImg,
  });

  @override
  State<_ChatWindow> createState() => _ChatWindowState();
}

class _ChatWindowState extends State<_ChatWindow> {
  List<Map<String, dynamic>> _messages = [];
  bool    _loading  = true;
  bool    _sending  = false;
  bool    _searching= false;
  String? _convId;
  String? _myId;

  final AudioRecorder _recorder    = AudioRecorder();
  final AudioPlayer   _audioPlayer = AudioPlayer();
  bool    _isRecording       = false;
  String? _currentPlayingId;
  int     _recordSeconds     = 0;
  Timer?  _recordTimer;
  Timer?  _pollTimer;

  final _inputCtrl  = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _init();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _currentPlayingId = null);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
    _audioPlayer.dispose();
    _inputCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // get my id from token
    final prefs = await SharedPreferences.getInstance();
    for (final k in ['auth_token', 'patient_access_token', 'access_token']) {
      final t = prefs.getString(k);
      if (t != null && t.isNotEmpty) {
        try {
          final parts   = t.split('.');
          final payload = jsonDecode(
              utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
          _myId = (payload['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier']
                  ?? payload['sub'] ?? payload['uid'])?.toString();
        } catch (_) {}
        break;
      }
    }

    setState(() => _loading = true);
    final convId = await _ChatApi.getOrCreateConversation(widget.targetId);
    if (!mounted) return;
    _convId = convId;
    if (_convId != null) {
      await _loadMessages();
      _startPolling();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadMessages() async {
    if (_convId == null) return;
    final msgs = await _ChatApi.getMessages(_convId!);
    if (!mounted) return;
    setState(() { _messages = msgs; _loading = false; });
    _scrollToBottom();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted || _convId == null) return;
      final msgs = await _ChatApi.getMessages(_convId!);
      if (!mounted) return;
      final prev = _messages.length;
      setState(() => _messages = msgs);
      if (msgs.length != prev) _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve:    Curves.easeOut,
        );
      }
    });
  }

  bool _isMine(Map<String, dynamic> m) =>
      _myId != null && m['senderId'] == _myId;

  Map<String, dynamic> _tmpMsg({String? content, String mediaType = 'Text', String? mediaUrl}) => {
        'messageId':  'tmp-${DateTime.now().millisecondsSinceEpoch}',
        'senderId':   _myId ?? '',
        'senderName': 'أنت',
        'content':    content,
        'mediaType':  mediaType,
        'mediaUrl':   mediaUrl,
        'sentAt':     DateTime.now().toIso8601String(),
        'isEdited':   false,
        'isDeleted':  false,
        'isRead':     false,
      };

  Future<void> _sendText() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending || _convId == null) return;
    _inputCtrl.clear();
    setState(() => _sending = true);
    final tmp = _tmpMsg(content: text);
    setState(() => _messages.add(tmp));
    _scrollToBottom();
    final res = await _ChatApi.sendText(_convId!, text);
    if (res != null && mounted) {
      setState(() {
        final i = _messages.indexWhere((m) => m['messageId'] == tmp['messageId']);
        if (i != -1) _messages[i] = res;
      });
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null || !mounted || _convId == null) return;
    final file = File(picked.path);
    final tmp  = _tmpMsg(mediaType: 'Image', mediaUrl: picked.path);
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();
    final res = await _ChatApi.sendImage(_convId!, file);
    if (res != null && mounted) {
      setState(() {
        final i = _messages.indexWhere((m) => m['messageId'] == tmp['messageId']);
        if (i != -1) _messages[i] = res;
      });
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty || !mounted || _convId == null) return;
    final filePath = result.files.single.path!;
    final fileName = result.files.single.name;
    final tmp      = _tmpMsg(mediaType: 'File', content: fileName);
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();
    final res = await _ChatApi.sendFile(_convId!, File(filePath));
    if (res != null && mounted) {
      setState(() {
        final i = _messages.indexWhere((m) => m['messageId'] == tmp['messageId']);
        if (i != -1) _messages[i] = res;
      });
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _startRecording() async {
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) return;
    final dir  = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(), path: path);
    setState(() { _isRecording = true; _recordSeconds = 0; });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecordingAndSend() async {
    _recordTimer?.cancel();
    if (!_isRecording) return;
    final path = await _recorder.stop();
    final secs = _recordSeconds;
    setState(() { _isRecording = false; _recordSeconds = 0; });
    if (path == null || !mounted || _convId == null) return;
    final tmp = _tmpMsg(mediaType: 'Voice');
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();
    final res = await _ChatApi.sendVoice(_convId!, File(path), secs.toString());
    if (res != null && mounted) {
      setState(() {
        final i = _messages.indexWhere((m) => m['messageId'] == tmp['messageId']);
        if (i != -1) _messages[i] = res;
      });
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.stop();
    setState(() { _isRecording = false; _recordSeconds = 0; });
  }

  Future<void> _toggleVoice(String msgId, String url) async {
    if (_currentPlayingId == msgId) {
      await _audioPlayer.stop();
      setState(() => _currentPlayingId = null);
    } else {
      setState(() => _currentPlayingId = msgId);
      await _audioPlayer.play(UrlSource(url));
    }
  }

  Future<void> _deleteMessage(String msgId) async {
    final ok = await _ChatApi.deleteMessage(msgId);
    if (ok && mounted) {
      setState(() => _messages.removeWhere((m) => m['messageId'] == msgId));
    }
  }

  void _showEditDialog(String msgId, String current) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title:   Text('تعديل الرسالة', style: GoogleFonts.cairo()),
        content: TextField(
          controller: ctrl,
          style: GoogleFonts.cairo(),
          decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kBlue),
            onPressed: () async {
              Navigator.pop(context);
              final newText = ctrl.text.trim();
              if (newText.isEmpty || newText == current) return;
              final ok = await _ChatApi.editMessage(msgId, newText);
              if (ok && mounted) {
                setState(() {
                  final i = _messages.indexWhere((m) => m['messageId'] == msgId);
                  if (i != -1) {
                    _messages[i] = Map.from(_messages[i])
                      ..['content']  = newText
                      ..['isEdited'] = true;
                  }
                });
              }
            },
            child: Text('حفظ', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showMsgOptions(String msgId, String content) {
    showModalBottomSheet(
      context:         context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
                color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: Colors.blue),
            title:   Text('تعديل الرسالة', style: GoogleFonts.cairo()),
            onTap:   () { Navigator.pop(context); _showEditDialog(msgId, content); },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title:   Text('حذف الرسالة', style: GoogleFonts.cairo(color: Colors.red)),
            onTap:   () { Navigator.pop(context); _deleteMessage(msgId); },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ── BUILD ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(children: [
        _buildTopBar(),
        if (_searching) _buildSearchBar(),
        Expanded(child: _buildMessages()),
        if (_isRecording)  _buildRecordingBar(),
        if (!_isRecording) _buildInputBar(),
      ]),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: _kBlue,
      padding: EdgeInsets.only(
        top:    MediaQuery.of(context).padding.top + 6,
        bottom: 10, left: 8, right: 8,
      ),
      child: Row(children: [
        IconButton(
          icon:      const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 2),
        _Avatar(imgUrl: widget.targetImg, name: widget.targetName, radius: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.targetName,
                style: GoogleFonts.cairo(
                    color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('متصل الآن',
                style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11)),
          ]),
        ),
        IconButton(
          icon: Icon(_searching ? Icons.close : Icons.search, color: Colors.white),
          onPressed: () => setState(() {
            _searching = !_searching;
            if (!_searching) _searchCtrl.clear();
          }),
        ),
      ]),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: TextField(
        controller: _searchCtrl,
        autofocus:  true,
        style:      GoogleFonts.cairo(fontSize: 13),
        decoration: InputDecoration(
          hintText:   'ابحث في الرسائل...',
          hintStyle:  GoogleFonts.cairo(color: Colors.grey, fontSize: 13),
          prefixIcon: const Icon(Icons.search, size: 18, color: Colors.grey),
          filled:     true,
          fillColor:  Colors.grey.shade100,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _kBlue));
    final query    = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _messages
        : _messages.where((m) =>
            (m['content'] ?? '').toString().toLowerCase().contains(query)).toList();
    if (filtered.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.chat_bubble_outline, size: 50, color: Colors.grey),
          const SizedBox(height: 10),
          Text(
            query.isEmpty ? 'ابدأ المحادثة مع ${widget.targetName}' : 'لا توجد رسائل تطابق البحث',
            style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey),
          ),
        ]),
      );
    }
    return ListView.builder(
      controller:  _scrollCtrl,
      padding:     const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount:   filtered.length,
      itemBuilder: (_, i) => _bubble(filtered[i]),
    );
  }

  Widget _buildRecordingBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color:  Colors.red.shade50,
        border: Border(top: BorderSide(color: Colors.red.shade200)),
      ),
      child: Row(children: [
        IconButton(onPressed: _cancelRecording,
            icon: const Icon(Icons.delete_outline, color: Colors.red), tooltip: 'إلغاء'),
        Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
            const SizedBox(width: 6),
            Text('جاري التسجيل... ${_recordSeconds}s',
                style: GoogleFonts.cairo(
                    color: Colors.red, fontWeight: FontWeight.w600, fontSize: 14)),
          ]),
        ),
        GestureDetector(
          onTap: _stopRecordingAndSend,
          child: Container(
            width: 44, height: 44,
            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
            child: const Icon(Icons.send, color: Colors.white, size: 20),
          ),
        ),
      ]),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(children: [
        _iconBtn(Icons.image_outlined,       _sendImage),
        _iconBtn(Icons.attach_file_outlined, _sendFile),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color:        Colors.grey.shade100,
              borderRadius: BorderRadius.circular(22),
              border:       Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              controller:  _inputCtrl,
              maxLines:    4,
              minLines:    1,
              style:       GoogleFonts.cairo(fontSize: 14),
              decoration:  InputDecoration(
                hintText:       'اكتب رسالة...',
                hintStyle:      GoogleFonts.cairo(color: Colors.grey, fontSize: 13),
                border:         InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              ),
              onSubmitted: (_) => _sendText(),
            ),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: _sendText,
          child: Container(
            width: 40, height: 40,
            decoration: const BoxDecoration(color: _kBlue, shape: BoxShape.circle),
            child: _sending
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onLongPressStart: (_) => _startRecording(),
          onLongPressEnd:   (_) => _stopRecordingAndSend(),
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: Colors.grey.shade200, shape: BoxShape.circle),
            child: Icon(Icons.mic, color: Colors.grey.shade700, size: 20),
          ),
        ),
      ]),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => IconButton(
        icon:        Icon(icon, color: Colors.grey.shade600, size: 22),
        onPressed:   onTap,
        padding:     EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      );

  Widget _bubble(Map<String, dynamic> m) {
    final isSent    = _isMine(m);
    final isTmp     = (m['messageId'] as String).startsWith('tmp');
    final mediaType = m['mediaType'] ?? 'Text';
    final mediaUrl  = m['mediaUrl']  as String?;
    final content   = m['content']   as String?;
    final isEdited  = m['isEdited']  == true;
    final msgId     = m['messageId'] as String;
    final sender    = m['senderName'] as String? ?? '';
    final rawTime   = m['sentAt']    as String?;
    final timeStr   = rawTime != null
        ? DateFormat('hh:mm a').format(DateTime.parse(rawTime))
        : '';

    Widget body;
    if (mediaType == 'Image' && mediaUrl != null) {
      body = GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => _FullImagePage(imageUrl: mediaUrl))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: mediaUrl.startsWith('/')
              ? Image.file(File(mediaUrl), width: 200, height: 160, fit: BoxFit.cover)
              : Image.network(mediaUrl, width: 200, height: 160, fit: BoxFit.cover,
                  loadingBuilder: (_, child, prog) => prog == null
                      ? child
                      : const SizedBox(
                          width: 200, height: 160,
                          child: Center(child: CircularProgressIndicator(color: _kBlue, strokeWidth: 2))),
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image, size: 40, color: Colors.grey)),
        ),
      );
    } else if (mediaType == 'File') {
      body = Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.insert_drive_file_outlined, color: Colors.white70, size: 20),
        const SizedBox(width: 6),
        Flexible(
          child: Text(content ?? 'ملف مرفق',
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.white),
              maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ]);
    } else if (mediaType == 'Voice' && mediaUrl != null) {
      final isPlaying = _currentPlayingId == msgId;
      body = GestureDetector(
        onTap: () => _toggleVoice(msgId, mediaUrl),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: isSent ? Colors.white.withOpacity(0.25) : _kBlue.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(isPlaying ? Icons.pause : Icons.play_arrow,
                color: isSent ? Colors.white : _kBlue, size: 20),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisSize: MainAxisSize.min, children: List.generate(12, (i) => Container(
                width: 3,
                height: (i % 3 == 0) ? 16.0 : (i % 3 == 1 ? 10.0 : 6.0),
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: isSent
                      ? Colors.white.withOpacity(isPlaying ? 1.0 : 0.6)
                      : _kBlue.withOpacity(isPlaying ? 1.0 : 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ))),
              const SizedBox(height: 4),
              Text('رسالة صوتية',
                  style: GoogleFonts.cairo(
                      fontSize: 11, color: isSent ? Colors.white70 : Colors.grey)),
            ]),
          ),
        ]),
      );
    } else {
      body = Text(
        content ?? '',
        style: GoogleFonts.cairo(
            fontSize: 14, color: isSent ? Colors.white : Colors.black87, height: 1.45),
      );
    }

    return GestureDetector(
      onLongPress: (isSent && !isTmp && mediaType == 'Text')
          ? () => _showMsgOptions(msgId, content ?? '')
          : null,
      child: Align(
        alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isSent && sender.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 10, left: 10, bottom: 2),
                child: Text(sender,
                    style: GoogleFonts.cairo(
                        fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
              ),
            Container(
              margin:      const EdgeInsets.symmetric(vertical: 3),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
              padding:     const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isSent ? _kBlue : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(14),
                  topRight:    const Radius.circular(14),
                  bottomLeft:  Radius.circular(isSent ? 14 : 3),
                  bottomRight: Radius.circular(isSent ? 3 : 14),
                ),
                border: isSent ? null : Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(
                    color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 1))],
              ),
              child: Column(
                crossAxisAlignment: isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  body,
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (isEdited)
                      Text('(معدّل) ',
                          style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: isSent ? Colors.white60 : Colors.grey)),
                    Text(timeStr,
                        style: GoogleFonts.cairo(
                            fontSize: 10,
                            color: isSent ? Colors.white70 : Colors.grey)),
                    if (isTmp) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.access_time, size: 10,
                          color: isSent ? Colors.white60 : Colors.grey),
                    ],
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  FULL IMAGE PAGE
// ═══════════════════════════════════════════════════════════════
class _FullImagePage extends StatelessWidget {
  final String imageUrl;
  const _FullImagePage({required this.imageUrl});
  @override
  Widget build(BuildContext context) {
    final isLocal = imageUrl.startsWith('/');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: InteractiveViewer(
          child: isLocal
              ? Image.file(File(imageUrl), fit: BoxFit.contain)
              : Image.network(imageUrl, fit: BoxFit.contain,
                  loadingBuilder: (_, child, prog) =>
                      prog == null ? child : const CircularProgressIndicator(color: Colors.white),
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image, color: Colors.white, size: 48)),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  NEAREST SERVICES PAGE  (main widget)
// ═══════════════════════════════════════════════════════════════
class NearestServicesPage extends StatefulWidget {
  const NearestServicesPage({super.key});
  @override
  State<NearestServicesPage> createState() => _NearestServicesPageState();
}

class _NearestServicesPageState extends State<NearestServicesPage>
    with SingleTickerProviderStateMixin {
  Position? _position;
  bool      _locationLoading = false;
  bool      _dataLoading     = false;
  String?   _locationError;
  double    _radiusKm        = 10;
  late TabController _tabController;
  List<NearbyDoctor>   _doctors    = [];
  List<NearbyPharmacy> _pharmacies = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _requestLocation() async {
    setState(() { _locationLoading = true; _locationError = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() { _locationError = 'خدمة الموقع مغلقة.'; _locationLoading = false; });
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() { _locationError = 'تم رفض إذن الموقع.'; _locationLoading = false; });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() { _position = pos; _locationLoading = false; });
      await _fetchAll();
    } catch (e) {
      setState(() { _locationError = 'حدث خطأ: $e'; _locationLoading = false; });
    }
  }

  Future<void> _fetchAll() async {
    if (_position == null) return;
    setState(() => _dataLoading = true);
    try {
      final results = await Future.wait([
        NearestServicesApi.fetchDoctors(
            lat: _position!.latitude, lng: _position!.longitude, radiusKm: _radiusKm),
        NearestServicesApi.fetchPharmacies(
            lat: _position!.latitude, lng: _position!.longitude, radiusKm: _radiusKm),
      ]);
      if (!mounted) return;
      setState(() {
        _doctors    = results[0] as List<NearbyDoctor>;
        _pharmacies = results[1] as List<NearbyPharmacy>;
        _dataLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _dataLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kSurface,
      body: SafeArea(
        child: Column(children: [
          _buildHeader(),
          if (_position == null) _buildLocationPrompt() else _buildContent(),
        ]),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [_kBlueDark, _kBlue],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(children: [
        Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
            ),
          ),
          const Spacer(),
          Text('أقرب خدمة ليك',
              style: GoogleFonts.cairo(
                  fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const Spacer(),
          const SizedBox(width: 36),
        ]),
        if (_position != null) ...[
          const SizedBox(height: 16),
          _buildRadiusSlider(),
        ],
      ]),
    );
  }

  Widget _buildRadiusSlider() {
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
          child: Text('${_radiusKm.toInt()} كم',
              style: GoogleFonts.cairo(fontSize: 15, color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        Text('نطاق البحث', style: GoogleFonts.cairo(fontSize: 14, color: Colors.white70)),
      ]),
      const SizedBox(height: 4),
      SliderTheme(
        data: SliderThemeData(
          activeTrackColor:   Colors.white,
          inactiveTrackColor: Colors.white.withOpacity(0.3),
          thumbColor:         Colors.white,
          overlayColor:       Colors.white.withOpacity(0.2),
          thumbShape:         const RoundSliderThumbShape(enabledThumbRadius: 10),
          trackHeight:        4,
        ),
        child: Slider(
          value:       _radiusKm, min: 1, max: 50, divisions: 49,
          onChanged:   (v) => setState(() => _radiusKm = v),
          onChangeEnd: (_) => _fetchAll(),
        ),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('50 كم', style: GoogleFonts.cairo(fontSize: 11, color: Colors.white54)),
        Text('1 كم',  style: GoogleFonts.cairo(fontSize: 11, color: Colors.white54)),
      ]),
    ]);
  }

  // ── Location Prompt ─────────────────────────────────────────
  Widget _buildLocationPrompt() {
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: _kBlue.withOpacity(0.08), shape: BoxShape.circle),
              child: Icon(Icons.location_on_rounded, size: 64, color: _kBlue.withOpacity(0.8)),
            ),
            const SizedBox(height: 24),
            Text('شاركنا موقعك',
                style: GoogleFonts.cairo(
                    fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1A1A2E))),
            const SizedBox(height: 10),
            Text('محتاجين موقعك الحالي عشان نعرف أقرب دكتور وصيدلية ومعمل ليك',
                style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey[600], height: 1.6),
                textAlign: TextAlign.center),
            if (_locationError != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.red.shade50, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200)),
                child: Row(children: [
                  Icon(Icons.error_outline, color: Colors.red.shade400, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_locationError!,
                        style: GoogleFonts.cairo(fontSize: 13, color: Colors.red.shade700),
                        textAlign: TextAlign.right),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _locationLoading ? null : _requestLocation,
                icon: _locationLoading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.my_location_rounded),
                label: Text(_locationLoading ? 'جاري التحديد...' : 'تحديد موقعي الآن',
                    style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Content ─────────────────────────────────────────────────
  Widget _buildContent() {
    return Expanded(
      child: Column(children: [
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Text('تم تحديد موقعك ✓',
                style: GoogleFonts.cairo(
                    fontSize: 13, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Icon(Icons.location_on, color: Colors.green.shade600, size: 16),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: TabBar(
            controller:          _tabController,
            labelStyle:          GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
            unselectedLabelStyle:GoogleFonts.cairo(fontSize: 11),
            labelColor:          _kBlue,
            unselectedLabelColor:Colors.grey[500],
            indicator: BoxDecoration(color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            indicatorSize:  TabBarIndicatorSize.tab,
            dividerColor:   Colors.transparent,
            tabs: const [
              Tab(icon: Icon(Icons.grid_view_rounded, size: 18),        text: 'الكل'),
              Tab(icon: Icon(Icons.medical_services_rounded, size: 18), text: 'دكاترة'),
              Tab(icon: Icon(Icons.local_pharmacy_rounded, size: 18),   text: 'صيدليات'),
              Tab(icon: Icon(Icons.science_rounded, size: 18),          text: 'معامل'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _dataLoading
              ? const Center(child: CircularProgressIndicator(color: _kBlue))
              : TabBarView(controller: _tabController, children: [
                  _buildAllTab(),
                  _buildDoctorsTab(),
                  _buildPharmaciesTab(),
                  _buildLabsTab(),
                ]),
        ),
      ]),
    );
  }

  // ── All Tab ──────────────────────────────────────────────────
  Widget _buildAllTab() {
    if (_doctors.isEmpty && _pharmacies.isEmpty) {
      return _buildEmpty('لا توجد خدمات قريبة في هذا النطاق');
    }
    return ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
      if (_doctors.isNotEmpty) ...[
        _sectionTitle('الدكاترة', Icons.medical_services_rounded, _doctors.length),
        ..._doctors.take(3).map(_buildDoctorCard),
        if (_doctors.length > 3)
          _seeMore('عرض كل الدكاترة', () => _tabController.animateTo(1)),
        const SizedBox(height: 16),
      ],
      if (_pharmacies.isNotEmpty) ...[
        _sectionTitle('الصيدليات', Icons.local_pharmacy_rounded, _pharmacies.length),
        ..._pharmacies.take(3).map(_buildPharmacyCard),
        if (_pharmacies.length > 3)
          _seeMore('عرض كل الصيدليات', () => _tabController.animateTo(2)),
      ],
      const SizedBox(height: 20),
    ]);
  }

  Widget _sectionTitle(String title, IconData icon, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
              color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
          child: Text('$count',
              style: GoogleFonts.cairo(fontSize: 12, color: _kBlue, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Text(title, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Icon(icon, color: _kBlue, size: 20),
      ]),
    );
  }

  Widget _seeMore(String label, VoidCallback onTap) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onTap,
          child: Text(label,
              style: GoogleFonts.cairo(fontSize: 13, color: _kBlue, fontWeight: FontWeight.w600)),
        ),
      );

  // ── Doctors Tab ──────────────────────────────────────────────
  Widget _buildDoctorsTab() {
    if (_doctors.isEmpty) return _buildEmpty('لا يوجد دكاترة قريبون في هذا النطاق');
    return ListView.builder(
      padding:     const EdgeInsets.symmetric(horizontal: 16),
      itemCount:   _doctors.length,
      itemBuilder: (_, i) => _buildDoctorCard(_doctors[i]),
    );
  }

  Widget _buildDoctorCard(NearbyDoctor d) {
    return Card(
      margin:      const EdgeInsets.only(bottom: 14),
      elevation:   4,
      shadowColor: Colors.black.withOpacity(0.08),
      color:       _kCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Distance + rating
            Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: _kBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Text(d.distanceKm != null ? d.distanceKm!.toStringAsFixed(1) : '—',
                      style: GoogleFonts.cairo(
                          fontSize: 16, fontWeight: FontWeight.bold, color: _kBlue)),
                  Text('كم', style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[600])),
                ]),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(d.rattingAverage.toStringAsFixed(1),
                      style: GoogleFonts.cairo(
                          fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(width: 3),
                  const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                ]),
              ),
            ]),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('د. ${d.fullName}',
                    style: GoogleFonts.cairo(
                        fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                    textAlign: TextAlign.right),
                if (d.degree?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Flexible(
                      child: Text(d.degree!,
                          style: GoogleFonts.cairo(
                              fontSize: 12, color: _kBlue, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.right, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.medical_services_outlined, size: 13, color: _kBlue),
                  ]),
                ],
                const SizedBox(height: 4),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Flexible(
                    child: Text(
                      '${d.city}${d.address.isNotEmpty ? " - ${d.address}" : ""}',
                      style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500]),
                      overflow: TextOverflow.ellipsis, textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.location_on_outlined, size: 13, color: Colors.grey[400]),
                ]),
                if (d.experience?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('${d.experience} سنة خبرة',
                        style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500])),
                    const SizedBox(width: 4),
                    Icon(Icons.work_history_rounded, size: 13, color: Colors.grey[400]),
                  ]),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.3),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(d.price > 0 ? '${d.price} ج.م' : 'غير محدد',
                        style: GoogleFonts.cairo(
                            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green[700])),
                    const SizedBox(width: 4),
                    Text('سعر الكشف',
                        style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[600])),
                  ]),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            // Photo
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 76, height: 100,
                decoration: BoxDecoration(
                    border: Border.all(color: _kBlue.withOpacity(0.2), width: 1.8),
                    borderRadius: BorderRadius.circular(12)),
                child: d.img != null && d.img!.isNotEmpty
                    ? Image.network(d.img!, width: 76, height: 100, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[100],
                            child: Icon(Icons.person_rounded, size: 38, color: Colors.grey[400])))
                    : Container(
                        color: Colors.grey[100],
                        child: Icon(Icons.person_rounded, size: 38, color: Colors.grey[400])),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(height: 1,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [
                Colors.transparent, Colors.grey[300]!, Colors.transparent,
              ]))),
          const SizedBox(height: 10),
          // ── 3 action buttons ──────────────────────────────────
          Row(children: [
            // حجز موعد
            Expanded(
              flex: 5,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => BookingPage(doctor: d.toMedixDoctorModel()))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('حجز موعد',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 5),
                  const Icon(Icons.calendar_month_rounded, size: 16),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            // مراسلة
            Expanded(
              flex: 4,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => _ChatWindow(
                          targetId:   d.id,
                          targetName: 'د. ${d.fullName}',
                          targetImg:  d.img,
                        ))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('مراسلة',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 5),
                  const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            // الملف الشخصي
            Expanded(
              flex: 3,
              child: OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DoctorProfilePage(doctorId: d.id))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kBlue,
                  side: const BorderSide(color: _kBlue, width: 1.6),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.person_outline_rounded, size: 17),
                  Text('الملف\nالشخصي',
                      style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center),
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  // ── Pharmacies Tab ───────────────────────────────────────────
  Widget _buildPharmaciesTab() {
    if (_pharmacies.isEmpty) return _buildEmpty('لا توجد صيدليات قريبة في هذا النطاق');
    return ListView.builder(
      padding:     const EdgeInsets.symmetric(horizontal: 16),
      itemCount:   _pharmacies.length,
      itemBuilder: (_, i) => _buildPharmacyCard(_pharmacies[i]),
    );
  }

  Widget _buildPharmacyCard(NearbyPharmacy p) {
    return Card(
      margin:      const EdgeInsets.only(bottom: 12),
      elevation:   4,
      shadowColor: Colors.black.withOpacity(0.07),
      color:       _kCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Distance
            Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Text(p.distance.toStringAsFixed(1),
                      style: GoogleFonts.cairo(
                          fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
                  Text('كم', style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[600])),
                ]),
              ),
              const SizedBox(height: 8),
              // Stars
              Row(mainAxisSize: MainAxisSize.min, children: List.generate(5, (i) => Icon(
                i < p.rate.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                color: i < p.rate.round() ? Colors.amber : Colors.grey[300],
                size: 13,
              ))),
            ]),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Flexible(
                    child: Text(p.name,
                        style: GoogleFonts.cairo(
                            fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                        textAlign: TextAlign.right, overflow: TextOverflow.ellipsis),
                  ),
                ]),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Flexible(
                    child: Text('${p.city}${p.address.isNotEmpty ? " - ${p.address}" : ""}',
                        style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500]),
                        overflow: TextOverflow.ellipsis, textAlign: TextAlign.right),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.location_on_outlined, size: 13, color: Colors.grey[400]),
                ]),
                if (p.phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(p.phone,
                        style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey[600])),
                    const SizedBox(width: 4),
                    Icon(Icons.phone_outlined, size: 13, color: Colors.grey[500]),
                  ]),
                ],
              ]),
            ),
            const SizedBox(width: 12),
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                    border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.8),
                    borderRadius: BorderRadius.circular(12)),
                child: p.imageUrl.isNotEmpty
                    ? Image.network(p.imageUrl, width: 72, height: 72, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[100],
                            child: Icon(Icons.local_pharmacy, size: 30, color: Colors.grey[400])))
                    : Container(
                        color: Colors.grey[100],
                        child: Icon(Icons.local_pharmacy, size: 30, color: Colors.grey[400])),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(height: 1,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [
                Colors.transparent, Colors.grey[300]!, Colors.transparent,
              ]))),
          const SizedBox(height: 10),
          // ── 2 action buttons ──────────────────────────────────
          Row(children: [
            // عرض الملف الشخصي
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => PharmacyProfilePage(pharmacy: p))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kBlue,
                  side: const BorderSide(color: _kBlue, width: 1.6),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('الملف الشخصي',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 5),
                  const Icon(Icons.storefront_outlined, size: 16),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            // مراسلة الصيدلية
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => _ChatWindow(
                          targetId:   p.id,
                          targetName: p.name,
                          targetImg:  p.imageUrl.isNotEmpty ? p.imageUrl : null,
                        ))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('مراسلة',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 5),
                  const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _buildLabsTab() => _buildEmpty('لا توجد معامل قريبة في هذه المنطقة');

  Widget _buildEmpty(String msg) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(msg,
              style: GoogleFonts.cairo(fontSize: 15, color: Colors.grey[500]),
              textAlign: TextAlign.center),
        ]),
      );
}