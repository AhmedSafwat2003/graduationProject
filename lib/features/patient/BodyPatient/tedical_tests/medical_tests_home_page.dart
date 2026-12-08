// lib/features/patient/BodyPatient/MedicalTests/medical_tests_home_page.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'scan_request_api_service.dart';
import 'upload_scan_images_page.dart';

class MedicalTestsHomePage extends StatefulWidget {
  const MedicalTestsHomePage({super.key});

  @override
  State<MedicalTestsHomePage> createState() => _MedicalTestsHomePageState();
}

class _MedicalTestsHomePageState extends State<MedicalTestsHomePage>
    with SingleTickerProviderStateMixin {
  // ─── ألوان ─────────────────────────────────────────────
  static const Color _primary     = Color(0xFF0165FB);
  static const Color _primaryDark = Color(0xFF0050CC);
  static const Color _accent      = Color(0xFF4DA3FF);
  static const Color _bgLight     = Color(0xFFF0F6FF);
  static const Color _textDark    = Color(0xFF0D1B3E);
  static const Color _textMuted   = Color(0xFF6B7FA3);

  // ─── حالة ──────────────────────────────────────────────
  List<dynamic> _requests = [];
  bool _loading = true;
  String? _errorMsg;
  String _selectedStatus = 'Pending';

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // ✅ كل الحالات الموجودة في الـ API
  final List<Map<String, String>> _statusOptions = [
    {'value': 'Pending',   'label': 'انتظار',      'icon': '⏳'},
    {'value': 'Uploaded',  'label': 'مرفوعة',      'icon': '📤'},
    {'value': 'Approved',  'label': 'مقبولة',      'icon': '✅'},
    {'value': 'Analyzed',  'label': 'تم التحليل',  'icon': '🔬'},
    {'value': 'Completed', 'label': 'مكتملة',      'icon': '🏁'},
    {'value': 'Rejected',  'label': 'مرفوض',       'icon': '🚫'},
    {'value': 'Cancelled', 'label': 'ملغي',         'icon': '❌'},
    {'value': 'Expired',   'label': 'منتهية',      'icon': '⌛'},
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _loadRequests();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── جلب الطلبات ─────────────────────────────────────────
  Future<void> _loadRequests() async {
    setState(() {
      _loading  = true;
      _errorMsg = null;
    });
    _fadeCtrl.reset();

    final result = await ScanRequestApiService.getAllPatientRequests(
      status: _selectedStatus,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as List? ?? [];
      setState(() {
        _requests = data;
        _loading  = false;
      });
      _fadeCtrl.forward();

      if (data.isEmpty) {
        debugPrint('⚠️ [MedicalTests] القائمة فاضية للـ status=$_selectedStatus');
      }
    } else {
      setState(() {
        _errorMsg = result['message'] ?? 'فشل في جلب البيانات';
        _loading  = false;
      });
    }
  }

  // ── الانتقال لصفحة الرفع ─────────────────────────────────
  Future<void> _openUpload(Map<String, dynamic> request) async {
    final refreshed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => UploadScanImagesPage(scanRequest: request),
      ),
    );
    if (refreshed == true) _loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [_buildSliverAppBar()],
        body: Column(
          children: [
            _buildStatusFilter(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ─── Sliver AppBar ────────────────────────────────────────
  Widget _buildSliverAppBar() => SliverAppBar(
    expandedHeight: 150,
    pinned: true,
    backgroundColor: _primary,
    elevation: 0,
    flexibleSpace: FlexibleSpaceBar(
      background: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_primary, _primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 36),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('طلبات الأشعة',
                            style: GoogleFonts.cairo(
                                fontSize: 24, fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        Text('تابع طلباتك وارفع الصور المطلوبة',
                            style: GoogleFonts.cairo(
                                fontSize: 13, color: Colors.white70)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_hospital_rounded,
                          color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.refresh_rounded, color: Colors.white),
        onPressed: _loadRequests,
        tooltip: 'تحديث',
      ),
    ],
  );

  // ─── شريط فلترة الحالة ───────────────────────────────────
  Widget _buildStatusFilter() => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true, // RTL
      child: Row(
        children: _statusOptions.map((opt) {
          final isSelected = opt['value'] == _selectedStatus;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GestureDetector(
              onTap: () {
                if (!isSelected) {
                  setState(() => _selectedStatus = opt['value']!);
                  _loadRequests();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? _primary : _bgLight,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: isSelected
                      ? [BoxShadow(
                          color: _primary.withOpacity(0.3),
                          blurRadius: 8, offset: const Offset(0, 2),
                        )]
                      : [],
                ),
                child: Text(
                  '${opt['icon']} ${opt['label']}',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : _textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );

  // ─── المحتوى الرئيسي ─────────────────────────────────────
  Widget _buildBody() {
    if (_loading) return _buildLoadingState();
    if (_errorMsg != null) return _buildErrorState();
    if (_requests.isEmpty) return _buildEmptyState();
    return _buildRequestsList();
  }

  Widget _buildLoadingState() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: _primary, strokeWidth: 3),
        const SizedBox(height: 16),
        Text('جارٍ تحميل الطلبات...',
            style: GoogleFonts.cairo(fontSize: 14, color: _textMuted)),
      ],
    ),
  );

  Widget _buildErrorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_rounded, size: 70, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text('حدث خطأ',
              style: GoogleFonts.cairo(
                  fontSize: 18, fontWeight: FontWeight.w700, color: _textDark)),
          const SizedBox(height: 8),
          Text(_errorMsg!,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(fontSize: 14, color: _textMuted)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadRequests,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            label: Text('إعادة المحاولة',
                style: GoogleFonts.cairo(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmptyState() {
    final Map<String, Map<String, String>> emptyMessages = {
      'Pending':   {'title': 'لا توجد طلبات معلّقة',   'sub': 'لم يطلب منك الطبيب أي أشعة حالياً'},
      'Uploaded':  {'title': 'لا توجد صور مرفوعة',     'sub': 'لم يتم رفع صور لأي طلب بعد'},
      'Approved':  {'title': 'لا توجد طلبات مقبولة',   'sub': 'لم يتم قبول أي طلب حتى الآن'},
      'Analyzed':  {'title': 'لا توجد نتائج بعد',      'sub': 'لم يتم تحليل أي أشعة حتى الآن'},
      'Completed': {'title': 'لا توجد طلبات مكتملة',   'sub': 'لم يتم إكمال أي طلب حتى الآن'},
      'Rejected':  {'title': 'لا توجد طلبات مرفوضة',  'sub': 'لم يُرفض أي طلب حتى الآن'},
      'Cancelled': {'title': 'لا توجد طلبات ملغاة',    'sub': 'لم تُلغَ أي طلبات حتى الآن'},
      'Expired':   {'title': 'لا توجد طلبات منتهية',   'sub': 'لا توجد طلبات منتهية الصلاحية'},
    };
    final msgs = emptyMessages[_selectedStatus] ??
        {'title': 'لا توجد طلبات حالياً', 'sub': 'لا توجد طلبات بهذه الحالة'};

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFF0F6FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.document_scanner_outlined,
                  size: 60, color: _accent),
            ),
            const SizedBox(height: 20),
            Text(msgs['title']!,
                style: GoogleFonts.cairo(
                    fontSize: 18, fontWeight: FontWeight.w700,
                    color: _textDark)),
            const SizedBox(height: 8),
            Text(msgs['sub']!,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                    fontSize: 14, color: _textMuted, height: 1.6)),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loadRequests,
              icon: const Icon(Icons.refresh_rounded, color: _primary, size: 18),
              label: Text('تحديث',
                  style: GoogleFonts.cairo(color: _primary, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsList() => FadeTransition(
    opacity: _fadeAnim,
    child: RefreshIndicator(
      onRefresh: _loadRequests,
      color: _primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _requests.length,
        itemBuilder: (_, i) {
          final req = Map<String, dynamic>.from(_requests[i] as Map);
          final status = req['status']?.toString() ?? '';
          // ✅ زر الرفع يظهر فقط لـ Pending
          final canUpload = status == 'Pending';
          return _ScanRequestCard(
            request: req,
            onUpload: canUpload ? () => _openUpload(req) : null,
          );
        },
      ),
    ),
  );
}

// ─── بطاقة طلب الأشعة ────────────────────────────────────────────────────────
class _ScanRequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback? onUpload;

  const _ScanRequestCard({required this.request, this.onUpload});

  static const Color _primary   = Color(0xFF0165FB);
  static const Color _bgLight   = Color(0xFFF0F6FF);
  static const Color _textDark  = Color(0xFF0D1B3E);
  static const Color _textMuted = Color(0xFF6B7FA3);

  // ✅ scanRequestId بييجي بالاسم ده من الـ API
  String get _scanRequestId =>
      request['scanRequestId']?.toString() ??
      request['id']?.toString() ?? '';

  // ✅ aiModelType ممكن int أو String
  String get _scanTypeAr {
    final raw = request['aiModelType'];
    final m = raw?.toString() ?? '';
    const intMap = <String, String>{
      '0': 'كشف ورم المخ',
      '1': 'تصنيف سرطان الجلد',
      '2': 'أشعة الصدر',
      '3': 'تحليل الدم CBC',
    };
    const nameMap = <String, String>{
      'BrainTumorDetection':      'كشف أورام المخ',
      'SkinCancerClassification': 'تصنيف سرطان الجلد',
      'ChestRayClassifcation':    'أشعة الصدر',
      'ChestXRay':                'أشعة الصدر',
      'CBCBloodTest':             'تحليل الدم CBC',
    };
    return nameMap[m] ?? intMap[m] ?? (m.isEmpty ? 'فحص أشعة' : m);
  }

  String get _doctorName =>
      request['doctorName']?.toString() ?? '';

  String get _notes =>
      request['doctorNote']?.toString() ??
      request['notes']?.toString() ?? '';

  String get _rejectReason =>
      request['rejectReason']?.toString() ??
      request['RejectReason']?.toString() ?? '';

  String get _cancelReason =>
      request['cancelReason']?.toString() ??
      request['CancelReason']?.toString() ?? '';

  String get _expirationDate =>
      request['expirationDate']?.toString() ?? '';

  String get _status =>
      request['status']?.toString() ?? 'Pending';

  int get _imagesCount =>
      (request['imagesCount'] as num?)?.toInt() ?? 0;

  bool get _hasReport =>
      request['hasReport'] == true;

  Color get _statusColor {
    switch (_status) {
      case 'Analyzed':
      case 'Completed':  return const Color(0xFF0165FB);
      case 'Approved':   return const Color(0xFF10B981);
      case 'Uploaded':   return const Color(0xFF6366F1);
      case 'Rejected':   return Colors.red;
      case 'Cancelled':  return Colors.orange;
      case 'Expired':    return Colors.grey;
      default:           return const Color(0xFFF59E0B); // Pending
    }
  }

  String get _statusLabel {
    switch (_status) {
      case 'Pending':   return 'قيد الانتظار ⏳';
      case 'Uploaded':  return 'مرفوعة 📤';
      case 'Approved':  return 'مقبولة ✅';
      case 'Analyzed':  return 'تم التحليل 🔬';
      case 'Completed': return 'مكتملة 🏁';
      case 'Rejected':  return 'مرفوض 🚫';
      case 'Cancelled': return 'ملغي ❌';
      case 'Expired':   return 'منتهية ⌛';
      default:          return _status;
    }
  }

  IconData get _statusIcon {
    switch (_status) {
      case 'Pending':   return Icons.pending_actions_rounded;
      case 'Uploaded':  return Icons.cloud_done_rounded;
      case 'Approved':  return Icons.check_circle_rounded;
      case 'Analyzed':  return Icons.biotech_rounded;
      case 'Completed': return Icons.task_alt_rounded;
      case 'Rejected':  return Icons.cancel_rounded;
      case 'Cancelled': return Icons.remove_circle_outline_rounded;
      case 'Expired':   return Icons.timer_off_rounded;
      default:          return Icons.info_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // ── شريط علوي ملوّن ──
            Container(height: 4, color: _statusColor),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [

                  // ── رأس البطاقة ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // شارة الحالة
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_statusIcon, color: _statusColor, size: 13),
                            const SizedBox(width: 4),
                            Text(_statusLabel,
                                style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _statusColor)),
                          ],
                        ),
                      ),
                      // نوع الأشعة + أيقونة
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_scanTypeAr,
                                  style: GoogleFonts.cairo(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: _textDark)),
                              if (_doctorName.isNotEmpty)
                                Text('د. $_doctorName',
                                    style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: _textMuted)),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _bgLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                                Icons.medical_information_rounded,
                                color: _primary, size: 20),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFEEF2FF)),
                  const SizedBox(height: 12),

                  // ── meta row: عدد الصور + تقرير ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_hasReport) ...[
                        _MetaChip(
                          icon: Icons.check_circle_outline,
                          label: 'تقرير منشور',
                          color: const Color(0xFF10B981),
                        ),
                        const SizedBox(width: 8),
                      ],
                      _MetaChip(
                        icon: Icons.image_outlined,
                        label: '$_imagesCount صورة',
                        color: _textMuted,
                      ),
                    ],
                  ),

                  // ── ملاحظات الدكتور ──
                  if (_notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.notes_rounded,
                      label: 'ملاحظات الطبيب',
                      value: _notes,
                    ),
                  ],

                  // ── سبب الرفض ──
                  if (_rejectReason.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.report_problem_rounded,
                      label: 'سبب الرفض',
                      value: _rejectReason,
                      valueColor: Colors.red.shade700,
                    ),
                  ],

                  // ── سبب الإلغاء ──
                  if (_cancelReason.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.info_outline_rounded,
                      label: 'سبب الإلغاء',
                      value: _cancelReason,
                      valueColor: Colors.orange.shade700,
                    ),
                  ],

                  // ── تاريخ الانتهاء ──
                  if (_expirationDate.isNotEmpty &&
                      _expirationDate != 'null' &&
                      _expirationDate != 'NULL') ...[
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.access_time_rounded,
                      label: 'صالح حتى',
                      value: _formatDate(_expirationDate),
                    ),
                  ],

                  // ── زر رفع الصور (Pending فقط) ──
                  if (onUpload != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onUpload,
                        icon: const Icon(Icons.cloud_upload_rounded,
                            color: Colors.white, size: 18),
                        label: Text('رفع صور الأشعة',
                            style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }
}

// ─── Meta Chip ────────────────────────────────────────────────────────────────
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(label,
            style: GoogleFonts.cairo(color: color, fontSize: 12)),
      ],
    );
  }
}

// ─── صف معلومة ───────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   value;
  final Color?   valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  static const Color _primary   = Color(0xFF0165FB);
  static const Color _textDark  = Color(0xFF0D1B3E);
  static const Color _textMuted = Color(0xFF6B7FA3);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: valueColor ?? _textDark,
                  fontWeight: FontWeight.w500)),
        ),
        const SizedBox(width: 6),
        Text('$label:',
            style: GoogleFonts.cairo(fontSize: 12, color: _textMuted)),
        const SizedBox(width: 6),
        Icon(icon, color: _primary, size: 15),
      ],
    );
  }
}