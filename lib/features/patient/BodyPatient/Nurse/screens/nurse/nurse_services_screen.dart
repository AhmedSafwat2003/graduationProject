import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/booking_api_service_nurse.dart';
import 'package:graduation_project/features/patient/BodyPatient/Nurse/screens/nurse/shared_widgets.dart';
class NurseServicesScreen extends StatefulWidget {
  const NurseServicesScreen({super.key});
  @override
  State<NurseServicesScreen> createState() => _NurseServicesScreenState();
}
class _NurseServicesScreenState extends State<NurseServicesScreen> {
  List<dynamic> _allServices = [];
  List<String> _myServiceIds = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        BookingApiServiceNurse.getAllServices(),
        BookingApiServiceNurse.getAllServicesForNurse(),
      ]);
      final all = results[0] as List<dynamic>;
      final mine = results[1] as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _allServices = all;
        _myServiceIds = mine.map((s) => s['id'].toString()).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }
  Future<void> _toggleService(String serviceId, bool isCurrentlyAdded) async {
    setState(() => _isSaving = true);
    try {
      if (isCurrentlyAdded) {
        final success = await BookingApiServiceNurse.removeServiceForNurse(serviceId);
        if (success) {
          setState(() {
            _myServiceIds.remove(serviceId);
          });
          _showToast('تم إزالة الخدمة بنجاح', isError: false);
        }
      } else {
        final success = await BookingApiServiceNurse.addServicesForNurse([serviceId]);
        if (success) {
          setState(() {
            _myServiceIds.add(serviceId);
          });
          _showToast('تم إضافة الخدمة بنجاح', isError: false);
        }
      }
    } catch (e) {
      _showToast(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }
  void _showToast(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'خدماتي التمريضية',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        body: Stack(
          children: [
            _isLoading
                ? const LoadingWidget()
                : _error != null
                    ? ErrorState(message: _error!, onRetry: _loadData)
                    : _buildServicesList(),
            if (_isSaving)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }
  Widget _buildServicesList() {
    if (_allServices.isEmpty) {
      return const EmptyStatetwo(
        title: 'لا يوجد خدمات متاحة',
        subtitle: 'لم يتم إضافة خدمات في النظام بعد.',
        icon: Icons.design_services_rounded,
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _allServices.length,
        itemBuilder: (context, index) {
          final service = _allServices[index];
          final sId = service['id'].toString();
          final name = service['name']?.toString() ?? 'خدمة بدون اسم';
          final desc = service['description']?.toString() ??
              'لا يوجد وصف متاح لهذه الخدمة حالياً.';
          final isAdded = _myServiceIds.contains(sId);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
              border: Border.all(
                color:
                    isAdded ? AppColors.primary.withOpacity(0.3) : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              title: Text(
                name,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textDark,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  desc,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textGrey,
                    height: 1.4,
                  ),
                ),
              ),
              trailing: Switch.adaptive(
                value: isAdded,
                activeColor: AppColors.primary,
                onChanged: (val) => _toggleService(sId, isAdded),
              ),
            ),
          );
        },
      ),
    );
  }
}