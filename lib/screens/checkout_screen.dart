import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';
import 'package:wassel_app/providers/cart_provider.dart';
import 'package:wassel_app/providers/order_provider.dart';
import 'package:wassel_app/providers/coupon_provider.dart';
import 'package:wassel_app/models/cart_item.dart';
import 'package:wassel_app/screens/customer/home_screen.dart';
import 'package:wassel_app/screens/customer/schedule_order_screen.dart';
import 'package:wassel_app/services/location_service.dart';
import 'package:wassel_app/utils/currency_utils.dart';
import 'package:wassel_app/screens/payment/payment_screen.dart';
import 'package:geolocator/geolocator.dart';

class CheckoutScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  
  const CheckoutScreen({
    super.key, 
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();
  String _paymentMethod = 'cash';
  bool _isLoading = false;
  bool _isApplyingCoupon = false;
  String? _couponErrorMessage;
  DateTime? _scheduledTime;
  Map<String, dynamic>? _createdOrder;
  
  // ✅ متغيرات حساب سعر التوصيل
  double _deliveryFee = 2.00;
  double _distance = 0;
  bool _calculatingDistance = true;

  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _calculateDeliveryFee();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  // ✅ حساب سعر التوصيل حسب المسافة
  Future<void> _calculateDeliveryFee() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null) {
      // جلب موقع المطعم من قاعدة البيانات
      final response = await supabase
          .from('restaurants')
          .select('latitude, longitude')
          .eq('id', widget.restaurantId)
          .maybeSingle();
      
      if (response != null) {
        final restaurantLat = response['latitude'] as double?;
        final restaurantLng = response['longitude'] as double?;
        
        if (restaurantLat != null && restaurantLng != null) {
          final userLocation = LatLng(position.latitude, position.longitude);
          final restaurantLocation = LatLng(restaurantLat, restaurantLng);
          
          _distance = LocationService.calculateDistance(userLocation, restaurantLocation);
          _deliveryFee = LocationService.estimateDeliveryFee(_distance);
        }
      }
      
      setState(() => _calculatingDistance = false);
    } else {
      setState(() => _calculatingDistance = false);
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      setState(() => _couponErrorMessage = 'الرجاء إدخال كود الخصم');
      return;
    }

    setState(() {
      _isApplyingCoupon = true;
      _couponErrorMessage = null;
    });

    final couponProvider = context.read<CouponProvider>();
    final cartProvider = context.read<CartProvider>();
    final subtotal = cartProvider.totalAmount;
    final total = subtotal + _deliveryFee;

    final isValid = await couponProvider.validateCoupon(code, total);

    if (!isValid && mounted) {
      setState(() {
        _couponErrorMessage = couponProvider.errorMessage;
        _isApplyingCoupon = false;
      });
    } else if (mounted) {
      setState(() => _isApplyingCoupon = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تطبيق الكوبون بنجاح'), backgroundColor: Colors.green),
      );
    }
  }

  void _removeCoupon() {
    context.read<CouponProvider>().removeCoupon();
    _couponController.clear();
    setState(() {
      _couponErrorMessage = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إزالة الكوبون'), backgroundColor: Colors.orange),
    );
  }

  // ✅ إنشاء الطلب أولاً والحصول على UUID الحقيقي
  Future<Map<String, dynamic>?> _createOrderFirst() async {
    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final couponProvider = context.read<CouponProvider>();
      
      final user = supabase.auth.currentUser;
      if (user == null) {
        throw Exception('الرجاء تسجيل الدخول أولاً');
      }

      if (cartProvider.items.isEmpty) {
        throw Exception('السلة فارغة');
      }

      final subtotal = cartProvider.totalAmount;
      final discountAmount = couponProvider.discountAmount;
      final totalPrice = (subtotal + _deliveryFee) - discountAmount;

      final order = await orderProvider.placeOrder(
        items: cartProvider.items,
        totalPrice: totalPrice,
        restaurantId: widget.restaurantId,
        address: _addressController.text,
        phoneNumber: _phoneController.text,
        notes: _notesController.text,
        scheduledTime: _scheduledTime,
      );

      return order;
    } catch (e) {
      print('Error creating order: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في إنشاء الطلب: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  // ✅ للدفع الإلكتروني: إنشاء الطلب أولاً ثم الانتقال للدفع
  Future<void> _proceedToElectronicPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // إنشاء الطلب أولاً
      final order = await _createOrderFirst();
      
      if (order == null) {
        throw Exception('فشل في إنشاء الطلب');
      }
      
      _createdOrder = order;
      
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final couponProvider = context.read<CouponProvider>();
      
      final subtotal = cartProvider.totalAmount;
      final discountAmount = couponProvider.discountAmount;
      final totalMRU = (subtotal + _deliveryFee) - discountAmount;
      
      final orderData = {
        'items': cartProvider.items.map((item) => ({
          'id': item.id,
          'name': item.name,
          'quantity': item.quantity,
          'price': item.price,
        })).toList(),
        'subtotal': subtotal,
        'delivery_fee': _deliveryFee,
        'discount': discountAmount,
        'total': totalMRU,
        'address': _addressController.text,
        'phone': _phoneController.text,
        'notes': _notesController.text,
        'scheduled_time': _scheduledTime?.toIso8601String(),
      };
      
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            totalAmountMRU: totalMRU,
            orderId: order['id'],
            restaurantName: widget.restaurantName,
            restaurantId: widget.restaurantId,
            orderData: orderData,
          ),
        ),
      );
      
      if (result == true) {
        // تم الدفع بنجاح
        final couponProvider = context.read<CouponProvider>();
        await couponProvider.recordCouponUsage(order['id']);
        
        final cartProvider = Provider.of<CartProvider>(context, listen: false);
        cartProvider.clearCart();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم إرسال الطلب بنجاح!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
          
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const CustomerHomeScreen()),
            (route) => false,
          );
        }
      } else {
        // الدفع فشل - حذف الطلب
        await _cancelOrder(order['id']);
      }
    } catch (e) {
      print('Error in payment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في الدفع: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ✅ إلغاء الطلب إذا فشل الدفع
  Future<void> _cancelOrder(String orderId) async {
    try {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      await orderProvider.cancelOrder(orderId);
      print('✅ تم إلغاء الطلب: $orderId');
    } catch (e) {
      print('❌ خطأ في إلغاء الطلب: $e');
    }
  }

  // ✅ للدفع عند الاستلام: إنشاء الطلب مباشرة
  Future<void> _placeCashOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final couponProvider = context.read<CouponProvider>();
      
      final user = supabase.auth.currentUser;
      
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('الرجاء تسجيل الدخول أولاً'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          Navigator.pop(context);
          Navigator.pushReplacementNamed(context, '/login');
        }
        return;
      }

      if (cartProvider.items.isEmpty) {
        throw Exception('السلة فارغة');
      }

      final subtotal = cartProvider.totalAmount;
      final discountAmount = couponProvider.discountAmount;
      final totalPrice = (subtotal + _deliveryFee) - discountAmount;

      final order = await orderProvider.placeOrder(
        items: cartProvider.items,
        totalPrice: totalPrice,
        restaurantId: widget.restaurantId,
        address: _addressController.text,
        phoneNumber: _phoneController.text,
        notes: _notesController.text,
        scheduledTime: _scheduledTime,
      );

      await couponProvider.recordCouponUsage(order['id']);
      cartProvider.clearCart();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إرسال الطلب بنجاح!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const CustomerHomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      print('Error placing order: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في إنشاء الطلب: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🟢 شاشة إتمام الطلب (CheckoutScreen) ظهرت بنجاح');
    print('📞 رقم الهاتف الحالي: ${_phoneController.text}');
    print('📍 العنوان الحالي: ${_addressController.text}');
    
    final cartProvider = Provider.of<CartProvider>(context);
    final couponProvider = context.watch<CouponProvider>();
    final subtotal = cartProvider.totalAmount;
    final discountAmount = couponProvider.discountAmount;
    final totalMRU = (subtotal + _deliveryFee) - discountAmount;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('إتمام الطلب'),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
      ),
      body: cartProvider.items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('السلة فارغة', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                    child: const Text('العودة للتسوق'),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // تفاصيل التوصيل
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.delivery_dining, color: Colors.deepOrange),
                              const SizedBox(width: 8),
                              const Text('تفاصيل التوصيل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _phoneController,
                            decoration: const InputDecoration(
                              labelText: 'رقم الهاتف',
                              prefixIcon: Icon(Icons.phone),
                              border: OutlineInputBorder(),
                              hintText: 'مثال: 12345678',
                            ),
                            keyboardType: TextInputType.phone,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'الرجاء إدخال رقم الهاتف';
                              if (value.length < 8) return 'الرجاء إدخال رقم هاتف صحيح';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _addressController,
                            decoration: InputDecoration(
                              labelText: 'عنوان التوصيل',
                              prefixIcon: const Icon(Icons.location_on),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.gps_fixed, color: Colors.deepOrange),
                                onPressed: () async {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('جاري تحديد موقعك...'), duration: Duration(seconds: 2)),
                                  );
                                  
                                  Position? position = await LocationService.showLocationDialog(context);
                                  
                                  if (position != null) {
                                    String address = await LocationService.getAddressFromLatLng(position);
                                    setState(() {
                                      _addressController.text = address;
                                    });
                                    
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('✅ تم تحديد موقعك بنجاح!'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('⚠️ تعذر تحديد موقعك. الرجاء إدخال العنوان يدوياً.'), backgroundColor: Colors.orange, duration: Duration(seconds: 3)),
                                    );
                                  }
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                            maxLines: 3,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'الرجاء إدخال عنوان التوصيل';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _notesController,
                            decoration: const InputDecoration(
                              labelText: 'ملاحظات إضافية (اختياري)',
                              prefixIcon: Icon(Icons.note),
                              border: OutlineInputBorder(),
                              hintText: 'مثال: الطابق الثالث، جرس الباب لا يعمل...',
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // زر جدولة الطلب
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      leading: const Icon(Icons.schedule, color: Colors.deepOrange),
                      title: const Text('جدولة الطلب'),
                      subtitle: Text(
                        _scheduledTime == null 
                            ? 'الآن (توصيل فوري)' 
                            : '${_scheduledTime!.day}/${_scheduledTime!.month}/${_scheduledTime!.year} الساعة ${_scheduledTime!.hour}:${_scheduledTime!.minute}',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ScheduleOrderScreen(
                              onTimeSelected: (time) {
                                setState(() => _scheduledTime = time);
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // حقل الكوبون
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('كود الخصم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _couponController,
                                  decoration: const InputDecoration(
                                    hintText: 'أدخل كود الخصم',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _isApplyingCoupon ? null : _applyCoupon,
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                                child: _isApplyingCoupon
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Text('تطبيق'),
                              ),
                            ],
                          ),
                          if (_couponErrorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(_couponErrorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                            ),
                          if (couponProvider.appliedCoupon != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                                  const SizedBox(width: 4),
                                  Text('تم تطبيق الخصم: ${couponProvider.appliedCoupon!.discountType == 'percentage' ? '${couponProvider.appliedCoupon!.discountValue}%' : '${couponProvider.appliedCoupon!.discountValue} أوقية'}'),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: _removeCoupon,
                                    child: const Icon(Icons.close, color: Colors.red, size: 16),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // طريقة الدفع
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.payment, color: Colors.deepOrange),
                              const SizedBox(width: 8),
                              const Text('طريقة الدفع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          RadioListTile(
                            title: const Text('الدفع عند الاستلام', style: TextStyle(fontWeight: FontWeight.w500)),
                            subtitle: const Text('ادفع عند استلام طلبك'),
                            value: 'cash',
                            groupValue: _paymentMethod,
                            onChanged: (value) => setState(() => _paymentMethod = value.toString()),
                            activeColor: Colors.deepOrange,
                          ),
                          RadioListTile(
                            title: const Text('Bankily / Sedad / Masrivi', style: TextStyle(fontWeight: FontWeight.w500)),
                            subtitle: Text('ادفع عبر ${CurrencyUtils.format(totalMRU)}'),
                            value: 'online',
                            groupValue: _paymentMethod,
                            onChanged: (value) => setState(() => _paymentMethod = value.toString()),
                            activeColor: Colors.deepOrange,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // ملخص الطلب
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.receipt, color: Colors.deepOrange),
                              const SizedBox(width: 8),
                              const Text('ملخص الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('المنتجات (${cartProvider.itemCount} منتج)', style: const TextStyle(fontSize: 14)),
                              Text(CurrencyUtils.format(subtotal), style: const TextStyle(fontSize: 14)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // ✅ رسوم التوصيل المحسنة
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('رسوم التوصيل', style: TextStyle(fontSize: 14)),
                              if (_calculatingDistance)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              else
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${_deliveryFee.toStringAsFixed(2)} MRU', style: const TextStyle(fontSize: 14)),
                                    Text(
                                      '${_distance.toStringAsFixed(1)} كم',
                                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          if (discountAmount > 0) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('الخصم', style: TextStyle(fontSize: 14)),
                                Text(
                                  '- ${CurrencyUtils.format(discountAmount)}',
                                  style: const TextStyle(fontSize: 14, color: Colors.green),
                                ),
                              ],
                            ),
                          ],
                          const Divider(height: 24, thickness: 1),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('الإجمالي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text(
                                CurrencyUtils.format(totalMRU),
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // زر تأكيد الطلب
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () {
                        if (_paymentMethod == 'online') {
                          _proceedToElectronicPayment();
                        } else {
                          _placeCashOrder();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                          : Text(_paymentMethod == 'online' ? 'متابعة للدفع' : 'تأكيد الطلب', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text('✓ معالجة آمنة للدفع', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ),
                ],
              ),
            ),
    );
  }
}