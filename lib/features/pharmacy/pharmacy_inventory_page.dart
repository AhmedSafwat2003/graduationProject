import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/pharmacy/pharmacy_dashboard_api_service.dart';

class PharmacyInventoryPage extends StatefulWidget {
  final String pharmacyId;
  const PharmacyInventoryPage({super.key, required this.pharmacyId});

  @override
  State<PharmacyInventoryPage> createState() => _PharmacyInventoryPageState();
}

class _PharmacyInventoryPageState extends State<PharmacyInventoryPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _filtered = [];
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_filter);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _filter() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? List.from(_all)
          : _all.where((m) {
              final n = (m['medicineName'] ?? '').toLowerCase();
              final c = (m['medicineCategory'] ?? '').toLowerCase();
              return n.contains(q) || c.contains(q);
            }).toList();
    });
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final r = await PharmacyDashboardApiService.getAllInventory();
    if (!mounted) return;
    if (r['success']) {
      final list = (r['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _all = list;
        _filtered = List.from(list);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      _snack(r['message'] ?? 'فشل تحميل المخزون', err: true);
    }
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: err ? Colors.red : Colors.green,
      duration: const Duration(seconds: 2),
    ));
  }

  // ══════════════════════════════════════════════
  // إضافة دواء:
  // Step 1: addProduct → يرجع { pharmcyProductId, name, ... }
  // Step 2: addToInventory بالـ pharmcyProductId
  // ✅ بسيط ومباشر — مفيش حاجة تانية محتاجينها
  // ══════════════════════════════════════════════
  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    bool isAvailable = true;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => _sheet(
          title: 'إضافة دواء جديد',
          ctx: ctx,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _field(nameCtrl, 'اسم الدواء *', 'مثال: بنادول'),
              const SizedBox(height: 12),
              _field(descCtrl, 'الوصف', 'مثال: مسكن للألم'),
              const SizedBox(height: 12),
              _field(catCtrl, 'الفئة *', 'مثال: مسكنات'),
              const SizedBox(height: 12),
              _field(priceCtrl, 'السعر (ج.م) *', '0.00', kb: TextInputType.number),
              const SizedBox(height: 12),
              _field(qtyCtrl, 'الكمية *', '0', kb: TextInputType.number),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('متوفر في المخزون', style: GoogleFonts.cairo(fontSize: 15)),
                const SizedBox(width: 8),
                Switch(
                  value: isAvailable,
                  activeColor: const Color(0xFF0165FB),
                  onChanged: (v) => set(() => isAvailable = v),
                ),
              ]),
              const SizedBox(height: 20),
              _submitBtn(
                label: 'إضافة الدواء',
                loading: saving,
                onTap: () async {
                  if (nameCtrl.text.isEmpty ||
                      catCtrl.text.isEmpty ||
                      priceCtrl.text.isEmpty ||
                      qtyCtrl.text.isEmpty) {
                    _snack('يرجى ملء الحقول المطلوبة (*)', err: true);
                    return;
                  }
                  set(() => saving = true);

                  // Step 1: إنشاء المنتج — يرجع pharmcyProductId مباشرة
                  final pr = await PharmacyDashboardApiService.addProduct(
                    name: nameCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                  );
                  if (!pr['success']) {
                    set(() => saving = false);
                    _snack(pr['message'] ?? 'فشل إضافة المنتج', err: true);
                    return;
                  }

                  // ✅ pharmcyProductId جاي مباشرة من الـ response
                  final pharmcyProductId = (pr['data']?['pharmcyProductId'] ?? '').toString();

                  // Step 2: إضافة للمخزون
                  final inv = await PharmacyDashboardApiService.addToInventory(
                    pharmacyProductId: pharmcyProductId,
                    price: double.tryParse(priceCtrl.text) ?? 0,
                    quantity: int.tryParse(qtyCtrl.text) ?? 0,
                    isAvailable: isAvailable,
                  );

                  set(() => saving = false);
                  if (mounted) Navigator.pop(ctx);
                  _snack(
                    inv['success'] ? 'تم إضافة الدواء بنجاح' : (inv['message'] ?? 'فشل'),
                    err: !inv['success'],
                  );
                  if (inv['success']) _load();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // تعديل دواء
  // ✅ UpdateMedicine بيشتغل بـ invetoryId فقط في الـ query — مفيش path id
  // ══════════════════════════════════════════════
  void _showEditDialog(Map<String, dynamic> med) {
    final inventoryId = (med['invetoryId'] ?? '').toString();
    if (inventoryId.isEmpty) {
      _snack('تعذّر التعديل — invetoryId غير موجود', err: true);
      return;
    }

    final nameCtrl = TextEditingController(text: med['medicineName'] ?? '');
    final catCtrl = TextEditingController(text: med['medicineCategory'] ?? '');
    final priceCtrl = TextEditingController(text: '${med['price'] ?? ''}');
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => _sheet(
          title: 'تعديل الدواء',
          ctx: ctx,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _field(nameCtrl, 'اسم الدواء', ''),
              const SizedBox(height: 12),
              _field(catCtrl, 'الفئة', ''),
              const SizedBox(height: 12),
              _field(priceCtrl, 'السعر (ج.م)', '', kb: TextInputType.number),
              const SizedBox(height: 20),
              _submitBtn(
                label: 'حفظ التعديلات',
                loading: saving,
                onTap: () async {
                  set(() => saving = true);
                  // ✅ بنبعت inventoryId فقط — مفيش productId في الـ path
                  final r = await PharmacyDashboardApiService.updateMedicine(
                    inventoryId: inventoryId,
                    price: double.tryParse(priceCtrl.text),
                    productName: nameCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                  );
                  set(() => saving = false);
                  if (mounted) Navigator.pop(ctx);
                  _snack(r['message'] ?? '', err: !r['success']);
                  if (r['success']) _load();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // تحديث الكمية
  // ✅ UpdateStock بيشتغل بـ invetoryId فقط — مفيش path id
  // ══════════════════════════════════════════════
  void _showStockDialog(Map<String, dynamic> med) {
    final inventoryId = (med['invetoryId'] ?? '').toString();
    if (inventoryId.isEmpty) {
      _snack('تعذّر التحديث — invetoryId غير موجود', err: true);
      return;
    }

    final qtyCtrl = TextEditingController(text: '${med['quantity'] ?? ''}');
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('تحديث الكمية',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(med['medicineName'] ?? '',
                  style: GoogleFonts.cairo(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(),
                decoration: InputDecoration(
                  hintText: 'الكمية الجديدة',
                  hintStyle: GoogleFonts.cairo(color: Colors.grey),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      set(() => saving = true);
                      // ✅ بنبعت inventoryId فقط
                      final r = await PharmacyDashboardApiService.updateStock(
                        inventoryId: inventoryId,
                        newQuantity: int.tryParse(qtyCtrl.text) ?? 0,
                      );
                      set(() => saving = false);
                      if (mounted) Navigator.pop(ctx);
                      _snack(r['message'] ?? '', err: !r['success']);
                      if (r['success']) _load();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0165FB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: saving
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('تحديث', style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ حذف — invetoryId فقط
  Future<void> _delete(Map<String, dynamic> med) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('حذف الدواء', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          'هل تريد حذف "${med['medicineName']}"؟\nلا يمكن التراجع.',
          style: GoogleFonts.cairo(),
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('حذف', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      final r = await PharmacyDashboardApiService.deleteMedicine(med['invetoryId'] ?? '');
      _snack(r['message'] ?? '', err: !r['success']);
      if (r['success']) _load();
    }
  }

  Widget _sheet({required String title, required BuildContext ctx, required Widget child}) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, String hint,
      {TextInputType kb = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          keyboardType: kb,
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
            filled: true,
            fillColor: Colors.grey.shade100,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF0165FB), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _submitBtn(
      {required String label, required bool loading, required VoidCallback onTap}) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0165FB),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0165FB),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('إدارة المخزون',
            style: GoogleFonts.cairo(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 20)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF0165FB),
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('إضافة دواء',
            style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF0165FB),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _searchCtrl,
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(),
              decoration: InputDecoration(
                hintText: 'ابحث باسم الدواء أو الفئة...',
                hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_all.any((m) => (m['quantity'] ?? 0) < 5))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      '⚠️ ${_all.where((m) => (m['quantity'] ?? 0) < 5).length} مخزون منخفض',
                      style: GoogleFonts.cairo(
                          color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE3F0FF),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${_filtered.length} دواء',
                    style: GoogleFonts.cairo(
                        color: const Color(0xFF0165FB),
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF0165FB)))
                : _filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.medication_outlined,
                                size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              _searchCtrl.text.isEmpty
                                  ? 'لا يوجد أدوية في المخزون'
                                  : 'لا توجد نتائج للبحث',
                              style: GoogleFonts.cairo(
                                  color: Colors.grey.shade500, fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _card(_filtered[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> med) {
    final available = med['isAvailable'] == true;
    final qty = (med['quantity'] ?? 0) as int;
    final isLow = qty < 5;
    final price = (med['price'] ?? 0).toDouble();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isLow ? Border.all(color: Colors.orange.shade300, width: 1.5) : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                itemBuilder: (_) => [
                  _menuItem('edit', Icons.edit, 'تعديل', const Color(0xFF0165FB)),
                  _menuItem('stock', Icons.inventory_2, 'تحديث الكمية', Colors.orange),
                  _menuItem('delete', Icons.delete_outline, 'حذف', Colors.red),
                ],
                onSelected: (v) {
                  if (v == 'edit') _showEditDialog(med);
                  if (v == 'stock') _showStockDialog(med);
                  if (v == 'delete') _delete(med);
                },
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(med['medicineName'] ?? '-',
                      style: GoogleFonts.cairo(
                          fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                  Text(med['medicineCategory'] ?? '-',
                      style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey.shade600)),
                ],
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: const Color(0xFFE3F0FF),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.medication, color: Color(0xFF0165FB), size: 24),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: available ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                  available ? 'متوفر' : 'غير متوفر',
                  style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: available ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600),
                ),
              ),
              Row(
                children: [
                  _bottomStat(
                    value: isLow ? '⚠️ $qty' : '$qty',
                    label: 'الكمية',
                    valueColor: isLow ? Colors.orange : Colors.black87,
                  ),
                  const SizedBox(width: 20),
                  _bottomStat(
                    value: '${price.toStringAsFixed(2)} ج.م',
                    label: 'السعر',
                    valueColor: const Color(0xFF0165FB),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.cairo()),
        ],
      ),
    );
  }

  Widget _bottomStat(
      {required String value, required String label, required Color valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(value,
            style: GoogleFonts.cairo(
                fontSize: 15, fontWeight: FontWeight.w700, color: valueColor)),
        Text(label,
            style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey.shade500)),
      ],
    );
  }
}