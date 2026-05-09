import 'package:supabase_flutter/supabase_flutter.dart';

class AIRecommendationService {
  final supabase = Supabase.instance.client;

  // ✅ اقتراح أطباق بناءً على تاريخ الطلبات (بدون استخدام category)
  Future<List<Map<String, dynamic>>> getRecommendations(String userId) async {
    try {
      final orders = await supabase
          .from('orders')
          .select('items')
          .eq('user_id', userId)
          .limit(10);

      // ✅ تحليل الوجبات المفضلة بدون استخدام category
      Map<String, int> itemCount = {};
      List<String> favoriteItemIds = [];

      for (var order in orders) {
        final items = order['items'] as List? ?? [];
        for (var item in items) {
          final itemId = item['id']?.toString();
          if (itemId != null) {
            itemCount[itemId] = (itemCount[itemId] ?? 0) + 1;
          }
        }
      }

      final sortedItems = itemCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      favoriteItemIds = sortedItems.take(5).map((e) => e.key).toList();

      // اقتراح وجبات مشابهة (بدون استخدام category)
      final recommendations = await supabase
          .from('menu_items')
          .select('*, restaurants(name)')
          .inFilter('id', favoriteItemIds)
          .limit(10);

      return recommendations;
    } catch (e) {
      print('Error getting recommendations: $e');
      return [];
    }
  }

  // ✅ اقتراح مطاعم قريبة مشابهة
  Future<List<Map<String, dynamic>>> getRestaurantRecommendations(
    String userId,
    double lat,
    double lng,
  ) async {
    try {
      final previousRestaurants = await supabase
          .from('orders')
          .select('restaurant_id')
          .eq('user_id', userId);

      final previousIds = previousRestaurants.map((o) => o['restaurant_id']).toList();

      final recommendations = await supabase
          .from('restaurants')
          .select()
          .not('id', 'in', previousIds.isEmpty ? null : previousIds)
          .limit(10);

      return recommendations;
    } catch (e) {
      print('Error getting restaurant recommendations: $e');
      return [];
    }
  }
}