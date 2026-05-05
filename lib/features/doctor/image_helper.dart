// ============================================
// Image Helper - نسخ الصورة لمكان دائم
// ============================================

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class ImageHelper {
  /// نسخ الصورة من المسار المؤقت لمكان دائم
  static Future<File?> copyImageToAppDirectory(File sourceFile) async {
    try {
      // التحقق من وجود الملف
      if (!await sourceFile.exists()) {
        print('❌ الملف غير موجود: ${sourceFile.path}');
        return null;
      }

      // الحصول على مجلد التطبيق
      final Directory appDir = await getApplicationDocumentsDirectory();
      
      // إنشاء مجلد للصور
      final Directory imagesDir = Directory('${appDir.path}/images');
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }

      // إنشاء اسم فريد للملف
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String extension = path.extension(sourceFile.path);
      final String newFileName = 'img_$timestamp$extension';
      final String newPath = '${imagesDir.path}/$newFileName';

      // نسخ الملف
      final File newFile = await sourceFile.copy(newPath);
      
      print('✅ تم نسخ الصورة: $newPath');
      print('   حجم الملف: ${await newFile.length()} bytes');
      
      return newFile;
    } catch (e) {
      print('❌ خطأ في نسخ الصورة: $e');
      return null;
    }
  }

  /// حذف الصور القديمة (تنظيف)
  static Future<void> cleanupOldImages() async {
    try {
      final Directory appDir = await getApplicationDocumentsDirectory();
      final Directory imagesDir = Directory('${appDir.path}/images');
      
      if (await imagesDir.exists()) {
        final List<FileSystemEntity> files = imagesDir.listSync();
        
        // حذف الملفات الأقدم من 7 أيام
        final DateTime cutoffDate = DateTime.now().subtract(const Duration(days: 7));
        
        for (var file in files) {
          if (file is File) {
            final FileStat stat = await file.stat();
            if (stat.modified.isBefore(cutoffDate)) {
              await file.delete();
              print('🗑️ تم حذف صورة قديمة: ${file.path}');
            }
          }
        }
      }
    } catch (e) {
      print('❌ خطأ في تنظيف الصور: $e');
    }
  }
}

// ============================================
// الاستخدام في DoctorRegisterPage:
// ============================================

/*
Future<void> _pickImage(String imageType) async {
  try {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    
    if (image != null) {
      // نسخ الصورة لمكان دائم
      final File? copiedImage = await ImageHelper.copyImageToAppDirectory(
        File(image.path),
      );
      
      if (copiedImage != null) {
        setState(() {
          if (imageType == 'profile') {
            _profileImage = copiedImage;
          } else if (imageType == 'certification') {
            _certificationImage = copiedImage;
          } else if (imageType == 'credentials') {
            _credentialsImage = copiedImage;
          }
        });
      } else {
        _showError('فشل حفظ الصورة. حاول مرة أخرى.');
      }
    }
  } catch (e) {
    print('❌ خطأ في اختيار الصورة: $e');
    _showError('حدث خطأ في اختيار الصورة');
  }
}
*/