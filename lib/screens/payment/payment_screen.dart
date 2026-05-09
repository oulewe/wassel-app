import 'package:flutter/material.dart';
import 'package:moosyl/moosyl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wassel_app/utils/currency_utils.dart';
import 'package:wassel_app/services/order_service.dart';
import 'package:wassel_app/services/print_service.dart';

class PaymentScreen extends StatefulWidget {
  final double totalAmountMRU;
  final String orderId;
  final String restaurantName;
  final String restaurantId;
  final Map<String, dynamic> orderData;
  final bool isTakeaway;
  
  const PaymentScreen({
    super.key,
    required this.totalAmountMRU,
    required this.orderId,
    required this.restaurantName,
    required this.restaurantId,
    required this.orderData,
    this.isTakeaway = false,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isLoading = false;
  String? _selectedMethod;
  bool _showQRCode = false;
  String _qrData = '';
  String _paymentStatus = 'pending';

  // ✅ التحقق مما إذا كان orderId هو UUID صحيح
  bool get _isValidUUID {
    return widget.orderId.contains('-') && widget.orderId.length == 36;
  }

  List<PaymentMethod> get _methods {
    if (widget.isTakeaway) {
      return [
        PaymentMethod(
          id: 'bankily', 
          name: 'Bankily', 
          icon: Icons.qr_code_scanner,
          description: 'الدفع عبر تطبيق Bankily',
          color: Colors.blue,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'masrivi', 
          name: 'Masrivi', 
          icon: Icons.account_balance_wallet,
          description: 'الدفع عبر محفظة Masrivi',
          color: Colors.purple,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'sedad', 
          name: 'Sedad', 
          icon: Icons.credit_card,
          description: 'الدفع عبر بطاقة Sedad',
          color: Colors.green,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'moov', 
          name: 'Moov Money', 
          icon: Icons.phone_android,
          description: 'الدفع عبر Moov Money',
          color: Colors.orange,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'cash_takeaway', 
          name: 'دفع نقدي (في المطعم)', 
          icon: Icons.money,
          description: 'ادفع نقداً عند استلام الطلب من المطعم',
          color: Colors.grey,
          isDigital: false,
        ),
      ];
    } else {
      return [
        PaymentMethod(
          id: 'bankily', 
          name: 'Bankily', 
          icon: Icons.qr_code_scanner,
          description: 'الدفع عبر تطبيق Bankily',
          color: Colors.blue,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'masrivi', 
          name: 'Masrivi', 
          icon: Icons.account_balance_wallet,
          description: 'الدفع عبر محفظة Masrivi',
          color: Colors.purple,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'sedad', 
          name: 'Sedad', 
          icon: Icons.credit_card,
          description: 'الدفع عبر بطاقة Sedad',
          color: Colors.green,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'moov', 
          name: 'Moov Money', 
          icon: Icons.phone_android,
          description: 'الدفع عبر Moov Money',
          color: Colors.orange,
          isDigital: true,
        ),
        PaymentMethod(
          id: 'cash', 
          name: 'الدفع عند الاستلام', 
          icon: Icons.money,
          description: 'ادفع نقداً عند استلام الطلب',
          color: Colors.grey,
          isDigital: false,
        ),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isTakeaway ? 'طريقة الدفع (استلام مباشر)' : 'طريقة الدفع'),
        backgroundColor: Colors.deepOrange,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.deepOrange.shade700, Colors.deepOrange.shade400],
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.isTakeaway ? 'المبلغ المطلوب' : 'المبلغ الإجمالي',
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        CurrencyUtils.format(widget.totalAmountMRU),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isTakeaway 
                            ? 'طلب استلام مباشر #${widget.orderId.substring(0, widget.orderId.length > 8 ? 8 : widget.orderId.length)}'
                            : 'طلب رقم #${widget.orderId.substring(0, widget.orderId.length > 8 ? 8 : widget.orderId.length)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'اختر طريقة الدفع',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      ..._methods.map((method) => _buildPaymentMethodCard(method)),
                    ],
                  ),
                ),
                
                const SizedBox(height: 80),
              ],
            ),
          ),
          
          if (_showQRCode)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'امسح QR Code للدفع',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        QrImageView(
                          data: _qrData,
                          version: QrVersions.auto,
                          size: 180,
                          eyeStyle: const QrEyeStyle(
                            color: Colors.black,
                            eyeShape: QrEyeShape.square,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            color: Colors.black,
                            dataModuleShape: QrDataModuleShape.square,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'المبلغ: ${CurrencyUtils.format(widget.totalAmountMRU)}',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => setState(() => _showQRCode = false),
                                child: const Text('إلغاء'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  setState(() => _showQRCode = false);
                                  _completePayment();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepOrange,
                                ),
                                child: const Text('تم الدفع'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading || _selectedMethod == null ? null : _processPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _selectedMethod != null 
                              ? 'ادفع ${CurrencyUtils.format(widget.totalAmountMRU)}'
                              : 'اختر طريقة الدفع',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard(PaymentMethod method) {
    final isSelected = _selectedMethod == method.id;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isSelected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected 
            ? BorderSide(color: Colors.deepOrange, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => setState(() => _selectedMethod = method.id),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: method.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(method.icon, color: method.color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      method.description,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle, color: Colors.deepOrange, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() => _isLoading = true);

    try {
      await _savePaymentMethodToDatabase();
      
      if (_selectedMethod == 'cash' || _selectedMethod == 'cash_takeaway') {
        await _processCashPayment();
      } else if (_selectedMethod == 'bankily') {
        await _processBankilyPayment();
      } else if (_selectedMethod == 'sedad') {
        await _processSedadPayment();
      } else if (_selectedMethod == 'masrivi') {
        await _processMasriviPayment();
      } else if (_selectedMethod == 'moov') {
        await _processMoovPayment();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الدفع: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ✅ تعديل دالة حفظ طريقة الدفع - تتجنب UUID غير الصحيح
  Future<void> _savePaymentMethodToDatabase() async {
    try {
      final supabase = Supabase.instance.client;
      
      final paymentMethodToSave = _selectedMethod == 'cash_takeaway' ? 'cash' : _selectedMethod;
      
      // ✅ فقط إذا كان orderId هو UUID صحيح (للتوصيل)
      if (_isValidUUID) {
        await supabase
            .from('orders')
            .update({
              'payment_method': paymentMethodToSave,
              'payment_status': 'completed',
              'payment_date': DateTime.now().toIso8601String(),
            })
            .eq('id', widget.orderId);
        
        print('✅ تم حفظ طريقة الدفع: $paymentMethodToSave للطلب: ${widget.orderId}');
      } else {
        // ✅ للاستلام المباشر، لا نحاول تحديث جدول orders
        print('⚠️ معرف مؤقت (للاستلام المباشر)، سيتم إنشاء الطلب بعد الدفع: ${widget.orderId}');
      }
    } catch (e) {
      print('❌ خطأ في حفظ طريقة الدفع: $e');
      // لا نعيد throw للاستلام المباشر
      if (_isValidUUID) {
        rethrow;
      }
    }
  }

  Future<void> _processCashPayment() async {
    _paymentStatus = 'pending';
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isTakeaway 
                ? 'تم إنشاء الطلب بنجاح، ستدفع نقداً عند الاستلام من المطعم'
                : 'تم إنشاء الطلب بنجاح، ستدفع عند الاستلام'
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  Future<void> _processBankilyPayment() async {
    final paymentData = {
      'amount': widget.totalAmountMRU,
      'order_id': widget.orderId,
      'merchant': widget.restaurantName,
      'restaurant_id': widget.restaurantId,
      'type': widget.isTakeaway ? 'takeaway' : 'delivery',
    };
    _qrData = paymentData.toString();
    setState(() => _showQRCode = true);
  }

  Future<void> _processSedadPayment() async {
    _paymentStatus = 'completed';
    await _completePayment();
  }

  Future<void> _processMasriviPayment() async {
    _paymentStatus = 'completed';
    await _completePayment();
  }

  Future<void> _processMoovPayment() async {
    _paymentStatus = 'completed';
    await _completePayment();
  }

  // ✅ تعديل دالة إكمال الدفع
  Future<void> _completePayment() async {
    try {
      final supabase = Supabase.instance.client;
      
      // ✅ فقط إذا كان orderId هو UUID صحيح
      if (_isValidUUID) {
        await supabase
            .from('orders')
            .update({
              'payment_status': 'completed',
              'payment_confirmed_at': DateTime.now().toIso8601String(),
            })
            .eq('id', widget.orderId);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم الدفع بنجاح'), backgroundColor: Colors.green),
        );
        
        await _notifyRestaurant();
        
        Navigator.pop(context, true);
      }
    } catch (e) {
      print('❌ خطأ في تأكيد الدفع: $e');
      if (_isValidUUID) {
        rethrow;
      } else {
        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    }
  }

  Future<void> _notifyRestaurant() async {
    try {
      final supabase = Supabase.instance.client;
      
      await supabase
          .from('notifications')
          .insert({
            'restaurant_id': widget.restaurantId,
            'order_id': widget.orderId,
            'title': widget.isTakeaway ? 'طلب استلام مباشر جديد - ${widget.restaurantName}' : 'طلب جديد - ${widget.restaurantName}',
            'message': 'طلب رقم ${widget.orderId.substring(0, widget.orderId.length > 8 ? 8 : widget.orderId.length)}\n'
                       'المبلغ: ${CurrencyUtils.format(widget.totalAmountMRU)}\n'
                       'طريقة الدفع: ${_getPaymentMethodName()}\n'
                       'نوع الطلب: ${widget.isTakeaway ? "استلام مباشر" : "توصيل"}\n'
                       'حالة الدفع: ${_paymentStatus == "completed" ? "مدفوع" : "عند الاستلام"}',
            'type': widget.isTakeaway ? 'new_takeaway_order' : 'new_order',
            'created_at': DateTime.now().toIso8601String(),
            'is_read': false,
          });
      
      print('✅ تم إرسال إشعار للمطعم');
    } catch (e) {
      print('❌ خطأ في إرسال الإشعار: $e');
    }
  }

  String _getPaymentMethodName() {
    if (_selectedMethod == 'cash_takeaway') return 'دفع نقدي (في المطعم)';
    if (_selectedMethod == 'cash') return 'الدفع عند الاستلام';
    
    final method = _methods.firstWhere(
      (m) => m.id == _selectedMethod,
      orElse: () => _methods.last,
    );
    return method.name;
  }
}

class PaymentMethod {
  final String id;
  final String name;
  final IconData icon;
  final String description;
  final Color color;
  final bool isDigital;
  
  PaymentMethod({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.color,
    required this.isDigital,
  });
}