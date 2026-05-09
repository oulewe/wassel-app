import 'package:supabase_flutter/supabase_flutter.dart';

class ShareService {
  final supabase = Supabase.instance.client;

  // إنشاء رابط مشاركة للطلب
  Future<String?> createShareLink(String orderId) async {
    try {
      final shareCode = _generateShareCode();
      
      final response = await supabase.from('order_share_links').insert({
        'order_id': orderId,
        'share_code': shareCode,
      }).select().single();
      
      // إنشاء رابط التطبيق
      final baseUrl = 'https://wassel.app/track';
      return 'MRUbaseUrl?code=MRUshareCode';
    } catch (e) {
      print('Error creating share link: MRUe');
      return null;
    }
  }

  // الحصول على بيانات الطلب عبر رمز المشاركة
  Future<Map<String, dynamic>?> getOrderByShareCode(String shareCode) async {
    try {
      final response = await supabase
          .from('order_share_links')
          .select('order_id')
          .eq('share_code', shareCode)
          .eq('expires_at >', DateTime.now().toIso8601String())
          .maybeSingle();
      
      if (response == null) return null;
      
      // ✅ تحديث عدد المشاهدات (الطريقة الصحيحة)
      final currentData = await supabase
          .from('order_share_links')
          .select('view_count')
          .eq('share_code', shareCode)
          .single();
      
      final newCount = (currentData['view_count'] as int? ?? 0) + 1;
      
      await supabase
          .from('order_share_links')
          .update({'view_count': newCount})
          .eq('share_code', shareCode);
      
      // جلب بيانات الطلب
      final order = await supabase
          .from('orders')
          .select('*, restaurants(name, latitude, longitude)')
          .eq('id', response['order_id'])
          .single();
      
      return order;
    } catch (e) {
      print('Error getting order by share code: MRUe');
      return null;
    }
  }

  // توليد رمز مشاركة عشوائي
  String _generateShareCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final now = DateTime.now().microsecondsSinceEpoch;
    final code = List.generate(8, (i) {
      final index = (now + i) % chars.length;
      return chars[index];
    }).join();
    return code;
  }
}
