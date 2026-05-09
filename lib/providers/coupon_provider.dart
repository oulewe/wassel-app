import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/coupon_model.dart';

class CouponProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  
  Coupon? _appliedCoupon;
  double _discountAmount = 0;
  bool _isValidating = false;
  String? _errorMessage;

  Coupon? get appliedCoupon => _appliedCoupon;
  double get discountAmount => _discountAmount;
  bool get isValidating => _isValidating;
  String? get errorMessage => _errorMessage;

  // التحقق من صحة الكوبون
  Future<bool> validateCoupon(String code, double orderTotal) async {
    _isValidating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await supabase
          .from('coupons')
          .select()
          .eq('code', code.toUpperCase())
          .eq('is_active', true)
          .maybeSingle();

      if (response == null) {
        _errorMessage = 'الكوبون غير صالح';
        _isValidating = false;
        notifyListeners();
        return false;
      }

      final coupon = Coupon.fromJson(response);

      if (!coupon.isValid) {
        _errorMessage = 'انتهت صلاحية الكوبون';
        _isValidating = false;
        notifyListeners();
        return false;
      }

      if (orderTotal < coupon.minOrderValue) {
        _errorMessage = 'الحد الأدنى للطلب هو \${coupon.minOrderValue} أوقية';
        _isValidating = false;
        notifyListeners();
        return false;
      }

      // التحقق من أن المستخدم لم يستخدم هذا الكوبون مسبقاً
      final user = supabase.auth.currentUser;
      if (user != null) {
        final usedCoupon = await supabase
            .from('user_coupons')
            .select()
            .eq('user_id', user.id)
            .eq('coupon_id', coupon.id)
            .maybeSingle();
        
        if (usedCoupon != null) {
          _errorMessage = 'لقد استخدمت هذا الكوبون مسبقاً';
          _isValidating = false;
          notifyListeners();
          return false;
        }
      }

      _appliedCoupon = coupon;
      _discountAmount = coupon.calculateDiscount(orderTotal);
      _isValidating = false;
      notifyListeners();
      return true;
      
    } catch (e) {
      _errorMessage = 'حدث خطأ في التحقق من الكوبون';
      _isValidating = false;
      notifyListeners();
      return false;
    }
  }

  // تطبيق الكوبون
  void applyCoupon(Coupon coupon, double orderTotal) {
    _appliedCoupon = coupon;
    _discountAmount = coupon.calculateDiscount(orderTotal);
    notifyListeners();
  }

  // إزالة الكوبون
  void removeCoupon() {
    _appliedCoupon = null;
    _discountAmount = 0;
    _errorMessage = null;
    notifyListeners();
  }

  // تسجيل استخدام الكوبون بعد إنشاء الطلب
  Future<void> recordCouponUsage(String orderId) async {
    if (_appliedCoupon == null) return;

    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      // تحديث عدد الاستخدامات
      await supabase
          .from('coupons')
          .update({'used_count': _appliedCoupon!.usedCount + 1})
          .eq('id', _appliedCoupon!.id);

      // تسجيل استخدام المستخدم
      await supabase.from('user_coupons').insert({
        'user_id': user.id,
        'coupon_id': _appliedCoupon!.id,
        'order_id': orderId,
      });

      removeCoupon();
    } catch (e) {
      print('Error recording coupon usage: MRUe');
    }
  }

  // الحصول على قائمة الكوبونات المتاحة
  Future<List<Coupon>> getAvailableCoupons() async {
    try {
      final response = await supabase
          .from('coupons')
          .select()
          .eq('is_active', true)
          .gt('end_date', DateTime.now().toIso8601String());
      
      return response.map((json) => Coupon.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching coupons: MRUe');
      return [];
    }
  }
}
