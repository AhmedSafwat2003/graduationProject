// health_monitoring.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:graduation_project/features/patient/BodyPatient/Health%20Monitoring/notifications_service.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:async';

import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class HealthMonitoring extends StatefulWidget {
  const HealthMonitoring({Key? key}) : super(key: key);

  @override
  _HealthMonitoringState createState() => _HealthMonitoringState();
}

class _HealthMonitoringState extends State<HealthMonitoring> {
  // ── Bluetooth ──────────────────────────────────────────
  BluetoothDevice? connectedDevice;
  bool isConnected = false;
  List<ScanResult> scanResults = [];
  StreamSubscription? _scanSubscription;
  StreamSubscription? _dataSubscription;

  // ── Health Data ────────────────────────────────────────
  double heartRate = 0;
  double temperature = 0;
  double oxygen = 0;
  bool alertStatus = false;
  String deviceId = '';

  // ── Location ───────────────────────────────────────────
  double latitude = 0.0;
  double longitude = 0.0;

  // ── Emergency ──────────────────────────────────────────
  String emergencyPhone = '';

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _loadEmergencyPhone();
    _startLocationTracking();
  }

  // ══════════════════════════════════════════════════════
  //  PERMISSIONS
  // ══════════════════════════════════════════════════════
  Future<void> _requestPermissions() async {
  Map<Permission, PermissionStatus> statuses = await [
    Permission.location,
    Permission.locationWhenInUse,
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.bluetoothAdvertise,
    Permission.sms,
  ].request();

  if (statuses[Permission.bluetoothScan] != PermissionStatus.granted ||
      statuses[Permission.bluetoothConnect] != PermissionStatus.granted) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('يرجى منح إذن البلوتوث من الإعدادات'),
          action: SnackBarAction(
            label: 'الإعدادات',
            onPressed: () => openAppSettings(),
          ),
        ),
      );
    }
  }
}

  // ══════════════════════════════════════════════════════
  //  LOAD EMERGENCY PHONE
  // ══════════════════════════════════════════════════════
  Future<void> _loadEmergencyPhone() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseDatabase.instance
          .ref('users/${user.uid}/profile/emergencyContact')
          .get();
      if (snapshot.exists) {
        setState(() => emergencyPhone = snapshot.value.toString());
      }
    }
  }

  // ══════════════════════════════════════════════════════
  //  GPS
  // ══════════════════════════════════════════════════════
  Future<void> _startLocationTracking() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;
      });
    } catch (e) {
      debugPrint('Location error: $e');
    }
  }

  // ══════════════════════════════════════════════════════
  //  BLUETOOTH SCAN & CONNECT
  // ══════════════════════════════════════════════════════
  Future<void> _startScan() async {
    scanResults.clear();
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      if (mounted) setState(() => scanResults = results);
    });

    await Future.delayed(const Duration(seconds: 5));
    await FlutterBluePlus.stopScan();
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 10));
      setState(() {
        connectedDevice = device;
        isConnected = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم الاتصال بـ ${device.platformName}')),
        );
      }

      List<BluetoothService> services = await device.discoverServices();
      for (BluetoothService service in services) {
        for (BluetoothCharacteristic c in service.characteristics) {
          if (c.properties.notify) {
            await c.setNotifyValue(true);
            _dataSubscription = c.onValueReceived.listen((value) {
              _processData(String.fromCharCodes(value));
            });
            break;
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل الاتصال: $e')),
        );
      }
    }
  }

  // ══════════════════════════════════════════════════════
  //  PROCESS DATA FROM DEVICE
  // ══════════════════════════════════════════════════════
  void _processData(String data) {
    try {
      final jsonData = jsonDecode(data);

      setState(() {
        deviceId    = jsonData['deviceId']     ?? '';
        heartRate   = (jsonData['heartRate']   ?? 0).toDouble();
        temperature = (jsonData['temperature'] ?? 0).toDouble();
        oxygen      = (jsonData['oxygen']      ?? 0).toDouble();
        alertStatus = jsonData['alert']        ?? false;
      });

      _sendToFirebase(jsonData);

      if (jsonData['emergency'] == true) _handleEmergency(); // ✅ موجودة تحت
      if (alertStatus) showNotification('تحذير صحي', 'القراءات غير طبيعية');
    } catch (e) {
      debugPrint('Parse error: $e');
    }
  }

  // ══════════════════════════════════════════════════════
  //  FIREBASE
  // ══════════════════════════════════════════════════════
  Future<void> _sendToFirebase(Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref       = FirebaseDatabase.instance.ref('users/${user.uid}');
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    await ref.child('realtime').set({
      'heartRate'  : data['heartRate'],
      'temperature': data['temperature'],
      'oxygen'     : data['oxygen'],
      'alert'      : data['alert'],
      'latitude'   : latitude,
      'longitude'  : longitude,
      'timestamp'  : timestamp,
      'deviceId'   : data['deviceId'],
    });

    await ref.child('history').push().set({
      'heartRate'  : data['heartRate'],
      'temperature': data['temperature'],
      'oxygen'     : data['oxygen'],
      'date'       : DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
      'latitude'   : latitude,
      'longitude'  : longitude,
    });

    if (data['alert'] == true) {
      await ref.child('alerts').push().set({
        'type'       : _getAlertType(data),
        'heartRate'  : data['heartRate'],
        'temperature': data['temperature'],
        'oxygen'     : data['oxygen'],
        'timestamp'  : timestamp,
        'handled'    : false,
      });
    }
  }

  String _getAlertType(Map<String, dynamic> data) {
    if (data['heartRate']   > 120)                           return 'نبض مرتفع';
    if (data['heartRate']   < 50  && data['heartRate']  > 0) return 'نبض منخفض';
    if (data['temperature'] > 38)                            return 'حرارة مرتفعة';
    if (data['oxygen']      < 90  && data['oxygen']     > 0) return 'أكسجين منخفض';
    return 'تنبيه عام';
  }

  // ══════════════════════════════════════════════════════
  //  EMERGENCY  ✅ الدالة دي كانت ناقصة — تمت إضافتها
  // ══════════════════════════════════════════════════════
  Future<void> _handleEmergency() async {
    await showNotification('⚠️ حالة طوارئ!', 'تم الضغط على زر الطوارئ');

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseDatabase.instance
          .ref('users/${user.uid}/alerts')
          .push()
          .set({
        'type'       : 'EMERGENCY',
        'heartRate'  : heartRate,
        'temperature': temperature,
        'oxygen'     : oxygen,
        'latitude'   : latitude,
        'longitude'  : longitude,
        'timestamp'  : DateTime.now().millisecondsSinceEpoch,
        'handled'    : false,
      });
    }

    await _sendEmergencySMS();
  }

  // ══════════════════════════════════════════════════════
  //  SMS via url_launcher
  // ══════════════════════════════════════════════════════
  Future<void> _sendEmergencySMS() async {
    if (emergencyPhone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('رقم الطوارئ غير محدد')),
        );
      }
      return;
    }

    final message =
        '⚠️ EMERGENCY ALERT!\n'
        'Heart Rate: ${heartRate.toInt()} bpm\n'
        'Temperature: ${temperature.toStringAsFixed(1)}°C\n'
        'SpO2: ${oxygen.toInt()}%\n'
        'Location: https://www.google.com/maps/search/?api=1&query=$latitude,$longitude\n'
        'Time: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())}';

    final Uri smsUri = Uri(
      scheme: 'sms',
      path: emergencyPhone,
      queryParameters: {'body': message},
    );

    try {
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم فتح تطبيق الرسائل')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذّر فتح تطبيق الرسائل')),
          );
        }
      }
    } catch (e) {
      debugPrint('SMS error: $e');
    }
  }

  // ══════════════════════════════════════════════════════
  //  DEVICES DIALOG
  // ══════════════════════════════════════════════════════
 void _showDevicesDialog() async {
  // ✅ تحقق من الـ permissions
  final scanStatus    = await Permission.bluetoothScan.status;
  final connectStatus = await Permission.bluetoothConnect.status;

  if (!scanStatus.isGranted || !connectStatus.isGranted) {
    await _requestPermissions();
    return;
  }

  // ✅ تحقق إن البلوتوث مدعوم
  if (!await FlutterBluePlus.isSupported) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('البلوتوث غير مدعوم على هذا الجهاز')),
      );
    }
    return;
  }

  // ✅ تحقق إن البلوتوث شغال
  final adapterState = await FlutterBluePlus.adapterState.first;
  if (adapterState != BluetoothAdapterState.on) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('يرجى تشغيل البلوتوث أولاً'),
          action: SnackBarAction(
            label: 'تشغيل',
            onPressed: () async {
              // ✅ على Android بس
              await FlutterBluePlus.turnOn();
            },
          ),
        ),
      );
    }
    return; // ✅ وقف هنا ومتكملش الـ scan
  }

  await _startScan();
  if (!mounted) return;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('اختر الساعة'),
      content: SizedBox(
        width: double.maxFinite,
        child: scanResults.isEmpty
            ? const Text('لا توجد أجهزة — تأكد من تشغيل البلوتوث')
            : ListView.builder(
                shrinkWrap: true,
                itemCount: scanResults.length,
                itemBuilder: (_, i) {
                  final device = scanResults[i].device;
                  return ListTile(
                    leading: const Icon(Icons.watch),
                    title: Text(device.platformName.isNotEmpty
                        ? device.platformName
                        : 'غير معروف'),
                    subtitle: Text(device.remoteId.toString()),
                    trailing: Text('${scanResults[i].rssi} dBm'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _connectToDevice(device);
                    },
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            _showDevicesDialog();
          },
          child: const Text('بحث مجدداً'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('إلغاء'),
        ),
      ],
    ),
  );
}
  // ══════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مراقبة الصحة'),
        actions: [
          IconButton(
            icon: Icon(isConnected
                ? Icons.bluetooth_connected
                : Icons.bluetooth_disabled),
            onPressed: _showDevicesDialog,
          ),
        ],
      ),
      body: isConnected ? _buildDashboard() : _buildNotConnected(),
    );
  }

  Widget _buildNotConnected() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bluetooth_disabled, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('غير متصل بالساعة',
              style: TextStyle(fontSize: 20, color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showDevicesDialog,
            icon: const Icon(Icons.bluetooth_searching),
            label: const Text('ابحث عن الأجهزة'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            color: alertStatus ? Colors.red.shade100 : Colors.green.shade100,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    alertStatus ? Icons.warning : Icons.check_circle,
                    color: alertStatus ? Colors.red : Colors.green,
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alertStatus ? 'تحذير!' : 'الحالة طبيعية',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text('الجهاز: $deviceId'),
                        if (latitude != 0)
                          Text(
                            'الموقع: ${latitude.toStringAsFixed(4)}, '
                            '${longitude.toStringAsFixed(4)}',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildHealthCard('نبض القلب',
              heartRate > 0 ? '${heartRate.toInt()}' : '--',
              'bpm', Icons.favorite, Colors.red,
              heartRate > 120 || (heartRate < 50 && heartRate > 0)),
          _buildHealthCard('درجة الحرارة',
              temperature > 0 ? temperature.toStringAsFixed(1) : '--',
              '°C', Icons.thermostat, Colors.orange,
              temperature > 38 || temperature < 35),
          _buildHealthCard('نسبة الأكسجين',
              oxygen > 0 ? '${oxygen.toInt()}' : '--',
              '%', Icons.air, Colors.blue,
              oxygen < 90 && oxygen > 0),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _handleEmergency, // ✅ الآن معرّفة
              icon: const Icon(Icons.emergency, size: 28),
              label: const Text('إرسال نداء طوارئ',
                  style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard(String title, String value, String unit,
      IconData icon, Color color, bool isAlert) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      color: isAlert ? Colors.red.shade50 : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                          TextStyle(fontSize: 16, color: Colors.grey[600])),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(value,
                          style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(unit,
                            style: TextStyle(
                                fontSize: 16, color: Colors.grey[600])),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isAlert)
              const Icon(Icons.warning, color: Colors.red, size: 32),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════
  //  DISPOSE
  // ══════════════════════════════════════════════════════
  @override
  void dispose() {
    _scanSubscription?.cancel();
    _dataSubscription?.cancel();
    connectedDevice?.disconnect();
    super.dispose();
  }
}