import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/models/menu_item_model.dart';

class MenuProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  List<MenuItemModel> _menuItems = [];
  bool _isLoading = false;
  String? _restaurantId;

  List<MenuItemModel> get menuItems => _menuItems;
  bool get isLoading => _isLoading;

  Future<void> init(String restaurantId) async {
    print('🏪 MenuProvider init - Restaurant ID: $restaurantId');
    _restaurantId = restaurantId;
    await fetchMenuItems();
  }

  Future<void> fetchMenuItems() async {
    if (_restaurantId == null) {
      print('❌ Restaurant ID is null, cannot fetch menu items');
      return;
    }

    _isLoading = true;
    // ✅ لا نستخدم notifyListeners() هنا لتجنب setState أثناء البناء
    // notifyListeners();

    try {
      print('📦 جلب قائمة الطعام للمطعم: $_restaurantId');
      
      final response = await supabase
          .from('menu_items')
          .select()
          .eq('restaurant_id', _restaurantId!);

      _menuItems = response.map((json) => MenuItemModel.fromJson(json)).toList();
      print('✅ تم جلب ${_menuItems.length} عنصر من القائمة');
      
    } catch (e) {
      print('❌ Error fetching menu items: $e');
    } finally {
      _isLoading = false;
      // ✅ notifyListeners بعد انتهاء التحميل
      notifyListeners();
    }
  }

  // ✅ الدالة المعدلة بشكل صحيح
  Future<void> addMenuItem(MenuItemModel item) async {
    try {
      print('📦 إضافة وجبة جديدة:');
      print('  - name: ${item.name}');
      print('  - restaurant_id: ${item.restaurantId}');
      print('  - price: ${item.price}');
      
      if (item.restaurantId.isEmpty) {
        throw Exception('restaurant_id لا يمكن أن يكون فارغاً');
      }
      
      final data = {
        'restaurant_id': item.restaurantId,
        'name': item.name,
        'price': item.price,
        'description': item.description,
        'image_url': item.imageUrl,
        'is_available': item.isAvailable,
      };
      
      print('📦 بيانات الإضافة: $data');
      
      final response = await supabase
          .from('menu_items')
          .insert(data)
          .select();

      if (response.isNotEmpty) {
        final newItem = MenuItemModel.fromJson(response.first);
        _menuItems.insert(0, newItem);
        notifyListeners();
        print('✅ تم إضافة الوجبة بنجاح مع ID: ${newItem.id}');
      }
    } catch (e) {
      print('❌ Error adding menu item: $e');
      rethrow;
    }
  }

  Future<void> updateMenuItem(MenuItemModel item) async {
    try {
      print('📦 تحديث وجبة: ${item.name}');
      
      await supabase
          .from('menu_items')
          .update(item.toJson())
          .eq('id', item.id);

      final index = _menuItems.indexWhere((i) => i.id == item.id);
      if (index != -1) {
        _menuItems[index] = item;
        notifyListeners();
        print('✅ تم تحديث الوجبة بنجاح');
      }
    } catch (e) {
      print('❌ Error updating menu item: $e');
      rethrow;
    }
  }

  Future<void> deleteMenuItem(String id) async {
    try {
      print('📦 حذف وجبة: $id');
      
      await supabase
          .from('menu_items')
          .delete()
          .eq('id', id);

      _menuItems.removeWhere((i) => i.id == id);
      notifyListeners();
      print('✅ تم حذف الوجبة بنجاح');
      
    } catch (e) {
      print('❌ Error deleting menu item: $e');
      rethrow;
    }
  }

  Future<void> toggleAvailability(String id, bool isAvailable) async {
    try {
      print('🔄 تغيير حالة الوجبة $id إلى ${isAvailable ? "متاحة" : "غير متاحة"}');
      
      await supabase
          .from('menu_items')
          .update({'is_available': isAvailable})
          .eq('id', id);

      final index = _menuItems.indexWhere((i) => i.id == id);
      if (index != -1) {
        _menuItems[index] = MenuItemModel(
          id: _menuItems[index].id,
          restaurantId: _menuItems[index].restaurantId,
          name: _menuItems[index].name,
          price: _menuItems[index].price,
          description: _menuItems[index].description,
          imageUrl: _menuItems[index].imageUrl,
          isAvailable: isAvailable,
        );
        notifyListeners();
        print('✅ تم تغيير الحالة بنجاح');
      }
    } catch (e) {
      print('❌ Error toggling availability: $e');
      rethrow;
    }
  }
  
  // ✅ دالة مساعدة لإضافة وجبات متعددة دفعة واحدة
  Future<void> addMultipleMenuItems(List<MenuItemModel> items) async {
    for (var item in items) {
      await addMenuItem(item);
    }
  }
  
  // ✅ دالة للبحث في القائمة
  List<MenuItemModel> searchMenuItems(String query) {
    if (query.isEmpty) return _menuItems;
    return _menuItems
        .where((item) => item.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
  
  // ✅ دالة للحصول على العناصر المتاحة فقط
  List<MenuItemModel> get availableItems {
    return _menuItems.where((item) => item.isAvailable).toList();
  }
  
  // ✅ إعادة تحميل القائمة
  Future<void> refreshMenu() async {
    await fetchMenuItems();
  }
  
  // ✅ الحصول على عنصر حسب المعرف
  MenuItemModel? getMenuItemById(String id) {
    try {
      return _menuItems.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }
}