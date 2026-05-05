import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
/// Medical Profile Page - صفحة ملفي الطبي
/// Optimized version with better performance

class MedicalProfilePage extends StatefulWidget {
  const MedicalProfilePage({Key? key}) : super(key: key);

  @override
  State<MedicalProfilePage> createState() => _MedicalProfilePageState();
}

class _MedicalProfilePageState extends State<MedicalProfilePage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  // حفظ الـ tabs في الـ memory عشان ما تتبنيش كل مرة
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    // تأخير تحميل البيانات لما الـ UI تخلص بناء
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    // TODO: Load data from backend
    // حط الـ API calls هنا
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // required for AutomaticKeepAliveClientMixin
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: _buildAppBar(),
      body: _isLoading ? _buildLoadingIndicator() : _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: const Color(0xFF0165FB),
      title: const Text(
        'ملفي الطبي',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          onPressed: () {
            // TODO: Navigate to notifications
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: const Color(0xFF0165FB),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF0165FB),
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.normal,
            ),
            tabs: const [
              Tab(text: 'الكل'),
              Tab(text: 'الوصفات'),
              Tab(text: 'التحاليل'),
              Tab(text: 'الأشعة'),
              Tab(text: 'الأدوية'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return const Center(
      child: CircularProgressIndicator(
        color: Color(0xFF0165FB),
      ),
    );
  }

  Widget _buildBody() {
    return TabBarView(
      controller: _tabController,
      // استخدم physics عشان الـ scroll يكون smooth
      physics: const BouncingScrollPhysics(),
      children: [
        _AllSection(onUploadPressed: _showUploadDialog),
        const _ListViewSection(
          emptyMessage: 'لا توجد وصفات طبية حالياً',
          emptyIcon: Icons.description_outlined,
        ),
        const _ListViewSection(
          emptyMessage: 'لا توجد تحاليل طبية',
          emptyIcon: Icons.science_outlined,
        ),
        const _ListViewSection(
          emptyMessage: 'لا توجد أشعة طبية',
          emptyIcon: Icons.medical_services_outlined,
        ),
        const _ListViewSection(
          emptyMessage: 'لا توجد أدوية مسجلة',
          emptyIcon: Icons.medication_outlined,
        ),
      ],
    );
  }

  // دوال رفع الصور
  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (image != null && mounted) {
        await _uploadImage(image);
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('حدث خطأ أثناء التقاط الصورة');
      }
      debugPrint('Camera error: $e');
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (image != null && mounted) {
        await _uploadImage(image);
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('حدث خطأ أثناء اختيار الصورة');
      }
      debugPrint('Gallery error: $e');
    }
  }

  Future<void> _uploadImage(XFile image) async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);

    try {
      // TODO: استبدل بالـ API call الحقيقي
      await Future.delayed(const Duration(seconds: 1));
      
      if (mounted) {
        _showSuccessSnackBar('تم رفع الملف بنجاح');
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('حدث خطأ أثناء رفع الملف');
      }
      debugPrint('Upload error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFF00C853),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showUploadDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _UploadBottomSheet(
        onCameraPressed: () {
          Navigator.pop(context);
          _pickImageFromCamera();
        },
        onGalleryPressed: () {
          Navigator.pop(context);
          _pickImageFromGallery();
        },
      ),
    );
  }
}

// Widget منفصل للـ All Section عشان الأداء
class _AllSection extends StatelessWidget {
  final VoidCallback onUploadPressed;
  
  const _AllSection({required this.onUploadPressed});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'الملفات الطبية',
            icon: Icons.folder_outlined,
          ),
          const SizedBox(height: 12),
          _ActionCard(
            icon: Icons.upload_file,
            title: 'رفع ملف',
            subtitle: 'رفع ملف طبي جديد',
            onTap: onUploadPressed,
          ),
          const SizedBox(height: 12),
          _ActionCard(
            icon: Icons.medical_information_outlined,
            title: 'ملفات طبية',
            subtitle: 'عرض جميع الملفات الطبية',
            onTap: () {
              // TODO: Navigate to medical files list
            },
          ),
          const SizedBox(height: 24),
          const _SectionHeader(
            title: 'إدارة الأذونات',
            icon: Icons.card_membership_outlined,
          ),
          const SizedBox(height: 12),
          _ActionCard(
            icon: Icons.credit_card,
            title: 'بطاقة الأذونات',
            subtitle: 'بطاقات الإذن والتصاريح الطبية',
            onTap: () {
              // TODO: Navigate to permission cards
            },
          ),
          
          const SizedBox(height: 24),
          const _SectionHeader(
            title: 'الإحصائيات الصحية',
            icon: Icons.analytics_outlined,
          ),
          const SizedBox(height: 12),
          const _HealthStatsCards(),
        ],
      ),
    );
  }
}

// Widget منفصل للـ List Views
class _ListViewSection extends StatelessWidget {
  final String emptyMessage;
  final IconData emptyIcon;

  const _ListViewSection({
    required this.emptyMessage,
    required this.emptyIcon,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: Replace with actual data
    final items = <dynamic>[];

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              emptyIcon,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return const SizedBox.shrink();
      },
    );
  }
}

// Widget منفصل للـ Section Header
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF0165FB),
          size: 24,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ],
    );
  }
}

// Widget منفصل للـ Action Card
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFE0E0E0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0165FB).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF0165FB),
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// Widget منفصل للإحصائيات
class _HealthStatsCards extends StatelessWidget {
  const _HealthStatsCards();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.insert_drive_file_outlined,
            title: '0',
            subtitle: 'ملف طبي',
            color: Color(0xFF0165FB),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.description_outlined,
            title: '0',
            subtitle: 'وصفة طبية',
            color: Color(0xFF00C853),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.science_outlined,
            title: '0',
            subtitle: 'تحليل',
            color: Color(0xFFFF6B35),
          ),
        ),
      ],
    );
  }
}

// Widget منفصل للـ Stat Card
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE0E0E0),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Widget منفصل للـ Upload Bottom Sheet
class _UploadBottomSheet extends StatelessWidget {
  final VoidCallback onCameraPressed;
  final VoidCallback onGalleryPressed;

  const _UploadBottomSheet({
    required this.onCameraPressed,
    required this.onGalleryPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'رفع ملف طبي',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              _UploadOption(
                icon: Icons.camera_alt_outlined,
                title: 'التقاط صورة',
                onTap: onCameraPressed,
              ),
              const SizedBox(height: 12),
              _UploadOption(
                icon: Icons.photo_library_outlined,
                title: 'اختيار من المعرض',
                onTap: onGalleryPressed,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget منفصل للـ Upload Option
class _UploadOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _UploadOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: const Color(0xFF0165FB),
              size: 24,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}