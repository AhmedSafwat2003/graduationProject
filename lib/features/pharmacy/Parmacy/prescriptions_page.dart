// lib/features/pharmacy/Parmacy/prescriptions_page.dart
// ✅ Prescription class اتشالت من هنا — بتيجي من pharmacy_models.dart بس

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ★ Prescription بتيجي من pharmacy_models — مش محتاج تعرّفها هنا
import 'package:graduation_project/features/pharmacy/Parmacy/pharmacy_models.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/chat_room_page.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';

// ─── Order Item (محلي — مش موجودة في pharmacy_models) ──────────
class OrderItem {
  final String inventoryId;
  final String medicineName;
  final double price;
  final int quantity;

  OrderItem({
    required this.inventoryId,
    required this.medicineName,
    required this.price,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
        'inventoryId': inventoryId,
        'medicineName': medicineName,
        'price': price,
        'quantity': quantity,
      };
}

// ─── API Service ─────────────────────────────────────────────────
class _Api {
  static const baseUrl = 'https://medix.runasp.net/api';

  static Future<Map<String, String>> headers({bool json = true}) async {
    final tok = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $tok',
      'accept': json ? 'application/json' : '*/*',
      if (json) 'Content-Type': 'application/json',
    };
  }

  // GET /api/Pharmacy/GetPharmacyPrescriptions?pharmacyId=
  static Future<List<Prescription>> getPrescriptions(String pharmacyId) async {
    final r = await http.get(
      Uri.parse('$baseUrl/Pharmacy/GetPharmacyPrescriptions?pharmacyId=$pharmacyId'),
      headers: await headers(json: false),
    );
    if (r.statusCode == 200) {
      final decoded = jsonDecode(r.body);
      List<dynamic> list;
      if (decoded is List) {
        list = decoded;
      } else if (decoded is Map && decoded.containsKey('\$values')) {
        list = decoded['\$values'] as List;
      } else if (decoded is Map && decoded.containsKey('data')) {
        list = decoded['data'] as List;
      } else {
        list = [decoded];
      }
      // ★ Prescription.fromJson من pharmacy_models مباشرة
      return list
          .map((e) => Prescription.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('فشل جلب الروشتات (${r.statusCode})');
  }

  // PATCH /api/Pharmacy/prescription/{id}/status
  static Future<bool> updateStatus(
    String prescriptionId,
    String status,
    String notes, {
    List<OrderItem>? items,
  }) async {
    final uri =
        Uri.parse('$baseUrl/Pharmacy/prescription/$prescriptionId/status')
            .replace(queryParameters: {
      'status': status,
      if (notes.isNotEmpty) 'pharmacyNotes': notes,
    });

    final r = await http.patch(
      uri,
      headers: await headers(),
      body: jsonEncode(items?.map((e) => e.toJson()).toList() ?? []),
    );
    return r.statusCode == 200;
  }

  static Future<List<Map<String, dynamic>>> getConversations() async {
    final r = await http.get(
      Uri.parse('$baseUrl/Chat/conversations'),
      headers: await headers(json: false),
    );
    if (r.statusCode == 200)
      return (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();
    return [];
  }

  static Future<String?> createConversation(String userId) async {
    final r = await http.post(
      Uri.parse('$baseUrl/Chat/conversation/$userId'),
      headers: await headers(json: false),
    );
    if (r.statusCode == 200)
      return jsonDecode(r.body)['conversationId'] as String?;
    return null;
  }
}

// ═══════════════════════════════════════════════════════════════
//  PrescriptionsPage
// ═══════════════════════════════════════════════════════════════
class PrescriptionsPage extends StatefulWidget {
  final String pharmacyId;
  final String currentUserId;

  const PrescriptionsPage({
    Key? key,
    required this.pharmacyId,
    this.currentUserId = '',
  }) : super(key: key);

  @override
  State<PrescriptionsPage> createState() => _PrescriptionsPageState();
}

class _PrescriptionsPageState extends State<PrescriptionsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  // ★ نوع صريح من pharmacy_models
  List<Prescription> _all = [];
  bool _loading = true;
  String? _error;
  String _myId = '';

  static const _tabs = ['الكل', 'قيد الانتظار', 'مؤكدة', 'مرفوضة'];
  static const _statusVals = [null, 'Pending', 'Confirmed', 'Rejected'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _resolveMyId();
    _load();
  }

  Future<void> _resolveMyId() async {
    if (widget.currentUserId.isNotEmpty) {
      setState(() => _myId = widget.currentUserId);
      return;
    }
    try {
      final tok = await PharmacyAuthenticationApiService.getAccessToken();
      if (tok == null || tok.isEmpty) return;
      final parts = tok.split('.');
      if (parts.length != 3) return;
      final payload = base64Url.normalize(parts[1]);
      final data = jsonDecode(utf8.decode(base64Url.decode(payload)))
          as Map<String, dynamic>;
      final id = data[
              'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'] ??
          data['sub'] ??
          '';
      if (mounted && id.toString().isNotEmpty)
        setState(() => _myId = id.toString());
    } catch (_) {}
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await _Api.getPrescriptions(widget.pharmacyId);
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) setState(() => _all = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Prescription> _filtered(String? status) =>
      status == null ? _all : _all.where((p) => p.status == status).toList();

  void _openImage(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _FullScreenImage(url: url)),
    );
  }

  Future<void> _openChat(Prescription p) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(children: [
          CircularProgressIndicator(color: Color(0xFF1A73E8)),
          SizedBox(width: 16),
          Text('جاري فتح المحادثة...'),
        ]),
      ),
    );
    try {
      final convs = await _Api.getConversations();
      String? conversationId;
      String otherName = 'المريض';

      final found = convs.where((c) =>
          c['otherPartyType'] == 'Patient' &&
          (c['conversationId'] as String?)?.isNotEmpty == true);

      if (found.isNotEmpty) {
        conversationId = found.first['conversationId'] as String;
        otherName = found.first['otherPartyName'] ?? 'المريض';
      } else {
        conversationId = await _Api.createConversation(p.patientId);
      }

      if (!mounted) return;
      Navigator.pop(context);

      if (conversationId == null || conversationId.isEmpty) {
        _snack('فشل إنشاء المحادثة', Colors.red);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            conversationId: conversationId!,
            title: otherName,
            currentUserId: _myId,
          ),
        ),
      );
    } catch (e) {
      if (mounted) { Navigator.pop(context); _snack('خطأ: $e', Colors.red); }
    }
  }

  void _showUpdateSheet(Prescription p) {
    String selectedStatus = p.status;
    final notesCtrl = TextEditingController(text: p.pharmacyNotes ?? '');
    final List<Map<String, TextEditingController>> itemCtrls = [_newItemCtrls()];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const Text('تحديث حالة الروشتة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'الحالة',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Pending',   child: Text('⏳ قيد الانتظار')),
                    DropdownMenuItem(value: 'Confirmed', child: Text('✅ مؤكدة')),
                    DropdownMenuItem(value: 'Rejected',  child: Text('❌ مرفوضة')),
                  ],
                  onChanged: (v) => setSheet(() => selectedStatus = v ?? selectedStatus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    labelText: 'ملاحظات الصيدلية',
                    hintText: 'أضف ملاحظاتك هنا...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                if (selectedStatus == 'Confirmed') ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => setSheet(() => itemCtrls.add(_newItemCtrls())),
                        icon: const Icon(Icons.add_circle, color: Color(0xFF1A73E8)),
                      ),
                      const Text('الأدوية المصروفة',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                  ...itemCtrls.asMap().entries.map((e) =>
                      _buildItemCard(e.key, e.value, itemCtrls, setSheet)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A73E8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);

                      // Optimistic update
                      final idx = _all.indexWhere((x) => x.id == p.id);
                      if (idx != -1 && mounted) {
                        setState(() {
                          _all[idx] = Prescription(
                            id: _all[idx].id,
                            patientId: _all[idx].patientId,
                            pharmacyId: _all[idx].pharmacyId,
                            prescriptionImg: _all[idx].prescriptionImg,
                            notes: _all[idx].notes,
                            status: selectedStatus,
                            createdAt: _all[idx].createdAt,
                            pharmacyNotes: notesCtrl.text,
                            orderId: _all[idx].orderId,
                            isDeleted: _all[idx].isDeleted,
                          );
                        });
                      }

                      List<OrderItem>? items;
                      if (selectedStatus == 'Confirmed') {
                        items = itemCtrls
                            .where((c) =>
                                c['medicineName']!.text.isNotEmpty &&
                                c['inventoryId']!.text.isNotEmpty)
                            .map((c) => OrderItem(
                                  inventoryId: c['inventoryId']!.text.trim(),
                                  medicineName: c['medicineName']!.text.trim(),
                                  price: double.tryParse(c['price']!.text) ?? 0,
                                  quantity: int.tryParse(c['quantity']!.text) ?? 1,
                                ))
                            .toList();
                      }

                      final ok = await _Api.updateStatus(
                          p.id, selectedStatus, notesCtrl.text, items: items);

                      if (!mounted) return;
                      if (ok) {
                        _snack('تم تحديث الحالة بنجاح ✅', Colors.green);
                        await _load();
                      } else {
                        // rollback
                        if (idx != -1 && mounted) {
                          setState(() {
                            _all[idx] = Prescription(
                              id: p.id,
                              patientId: p.patientId,
                              pharmacyId: p.pharmacyId ?? '',
                              prescriptionImg: p.prescriptionImg,
                              notes: p.notes,
                              status: p.status,
                              createdAt: p.createdAt,
                              pharmacyNotes: p.pharmacyNotes,
                              orderId: p.orderId,
                              isDeleted: p.isDeleted,
                            );
                          });
                        }
                        _snack('فشل تحديث الحالة ❌', Colors.red);
                      }
                    },
                    child: const Text('حفظ', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Map<String, TextEditingController> _newItemCtrls() => {
        'inventoryId': TextEditingController(),
        'medicineName': TextEditingController(),
        'price': TextEditingController(),
        'quantity': TextEditingController(),
      };

  Widget _buildItemCard(
    int idx,
    Map<String, TextEditingController> c,
    List<Map<String, TextEditingController>> all,
    StateSetter setSheet,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1A73E8).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (idx > 0)
                IconButton(
                  onPressed: () => setSheet(() => all.removeAt(idx)),
                  icon: const Icon(Icons.remove_circle, color: Colors.red, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              Text('دواء ${idx + 1}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF1A73E8))),
            ],
          ),
          const SizedBox(height: 8),
          _fld(c['medicineName']!, 'اسم الدواء', rtl: true),
          const SizedBox(height: 8),
          _fld(c['inventoryId']!, 'Inventory ID'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _fld(c['quantity']!, 'الكمية', num: true)),
            const SizedBox(width: 8),
            Expanded(child: _fld(c['price']!, 'السعر (جنيه)', num: true)),
          ]),
        ],
      ),
    );
  }

  Widget _fld(TextEditingController ctrl, String label,
      {bool rtl = false, bool num = false}) {
    return TextField(
      controller: ctrl,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      keyboardType:
          num ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        fillColor: Colors.white,
        filled: true,
      ),
    );
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
    ));
  }

  // ── Helpers ──────────────────────────────────────────────────
  static Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'pending':   return const Color(0xFFFF9800);
      case 'confirmed': return const Color(0xFF4CAF50);
      case 'rejected':  return const Color(0xFFF44336);
      default:          return Colors.grey;
    }
  }

  static String _statusAr(String s) {
    switch (s.toLowerCase()) {
      case 'pending':   return 'قيد الانتظار';
      case 'confirmed': return 'مؤكدة';
      case 'rejected':  return 'مرفوضة';
      default:          return s;
    }
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  '
          '${dt.hour.toString().padLeft(2,'0')}:'
          '${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) { return iso; }
  }

  // ── كارد الروشتة ─────────────────────────────────────────────
  Widget _buildCard(Prescription p) {
    final c = _statusColor(p.status);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      shadowColor: c.withOpacity(0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _openImage(p.prescriptionImg),
                  child: Stack(
                    children: [
                      Hero(
                        tag: 'prescription_${p.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            p.prescriptionImg,
                            width: 72, height: 72, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 72, height: 72,
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.image, color: Colors.grey),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 4, right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4)),
                          child: const Icon(Icons.zoom_in, color: Colors.white, size: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(_statusAr(p.status),
                            style: TextStyle(
                                color: c, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      const SizedBox(height: 6),
                      Text(_formatDate(p.createdAt),
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      if (p.notes != null && p.notes!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('ملاحظات المريض: ${p.notes}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                      if (p.pharmacyNotes != null && p.pharmacyNotes!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('ردنا: ${p.pharmacyNotes}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1A73E8),
                                fontWeight: FontWeight.w500)),
                      ],
                      if (p.orderId != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('تم إنشاء طلب ✓',
                              style: TextStyle(color: Colors.green, fontSize: 10)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: const Text('مراسلة المريض'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF075E54),
                      side: const BorderSide(color: Color(0xFF075E54)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () => _openChat(p),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('تحديث الحالة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A73E8),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      elevation: 0,
                    ),
                    onPressed: () => _showUpdateSheet(p),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('الروشتات', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1A73E8)))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A73E8),
                            foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tab,
                  children: _statusVals.map((sv) {
                    final list = _filtered(sv);
                    if (list.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.description_outlined,
                                size: 64, color: Colors.grey.withOpacity(0.4)),
                            const SizedBox(height: 12),
                            Text(
                              sv == null ? 'لا توجد روشتات' : 'لا توجد روشتات ${_statusAr(sv)}',
                              style: const TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _load,
                      color: const Color(0xFF1A73E8),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _buildCard(list[i]),
                      ),
                    );
                  }).toList(),
                ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Full Screen Image
// ═══════════════════════════════════════════════════════════════
class _FullScreenImage extends StatelessWidget {
  final String url;
  const _FullScreenImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('الروشتة', style: TextStyle(color: Colors.white)),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5.0,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                      : null,
                  color: Colors.white,
                ),
              );
            },
            errorBuilder: (_, __, ___) => const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, color: Colors.white54, size: 64),
                SizedBox(height: 12),
                Text('تعذّر تحميل الصورة', style: TextStyle(color: Colors.white54)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}