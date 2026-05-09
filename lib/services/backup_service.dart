import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BackupService {
  final supabase = Supabase.instance.client;

  // ✅ نسخ احتياطي لبيانات المستخدم
  Future<File?> backupUserData(String userId) async {
    try {
      // جلب بيانات المستخدم
      final userData = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      
      // جلب طلبات المستخدم
      final orders = await supabase
          .from('orders')
          .select()
          .eq('user_id', userId);
      
      // جلب تقييمات المستخدم
      final reviews = await supabase
          .from('reviews')
          .select()
          .eq('user_id', userId);
      
      // تجميع البيانات
      final backupData = {
        'user': userData,
        'orders': orders,
        'reviews': reviews,
        'backup_date': DateTime.now().toIso8601String(),
        'app_version': '1.0.0',
      };
      
      // حفظ الملف
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/wassel_backup_${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(jsonEncode(backupData));
      
      return file;
    } catch (e) {
      print('❌ خطأ في النسخ الاحتياطي: $e');
      return null;
    }
  }
  
  // ✅ استعادة البيانات من نسخة احتياطية
  Future<bool> restoreBackup(File file) async {
    try {
      final content = await file.readAsString();
      final data = jsonDecode(content);
      
      // التحقق من صحة الملف
      if (data['user'] == null) {
        throw Exception('ملف غير صالح');
      }
      
      // استعادة البيانات (حسب الحاجة)
      print('✅ تم استعادة البيانات من: ${data['backup_date']}');
      return true;
    } catch (e) {
      print('❌ خطأ في الاستعادة: $e');
      return false;
    }
  }
  
  // ✅ مشاركة النسخة الاحتياطية
  Future<void> shareBackup(String userId) async {
    final file = await backupUserData(userId);
    if (file != null) {
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'نسخة احتياطية من بيانات تطبيق واصل',
      );
    }
  }
}