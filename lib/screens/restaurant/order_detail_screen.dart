import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/models/restaurant_order_model.dart';
import 'package:wassel_app/providers/restaurant_order_provider.dart';
import 'package:wassel_app/utils/currency_utils.dart';
import 'package:wassel_app/services/print_service.dart'; // ✅ أضف هذا

class RestaurantOrderDetailScreen extends StatefulWidget {
  final RestaurantOrderModel order;
  const RestaurantOrderDetailScreen({super.key, required this.order});

  @override
  State<RestaurantOrderDetailScreen> createState() => _RestaurantOrderDetailScreenState();
}

class _RestaurantOrderDetailScreenState extends State<RestaurantOrderDetailScreen> {
  bool _isLoading = false;

  // ✅ دالة للحصول على اسم طريقة الدفع
  String _getPaymentMethodName(String? method) {
    switch (method) {
      case 'cash':
        return 'الدفع عند الاستلام';
      case 'bankily':
        return 'Bankily';
      case 'sedad':
        return 'Sedad';
      case 'masrivi':
        return 'Masrivi';
      case 'moov':
        return 'Moov Money';
      default:
        return method ?? 'غير محدد';
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isLoading = true);

    try {
      final provider = Provider.of<RestaurantOrderProvider>(context, listen: false);
      await provider.updateOrderStatus(widget.order.id, newStatus);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث حالة الطلب'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getNextStatus(String action) {
    switch (action) {
      case 'Accept': return 'preparing';
      case 'Reject': return 'cancelled';
      case 'Mark as Ready': return 'ready';
      case 'Start Delivery': return 'delivering';
      case 'Mark as Delivered': return 'delivered';
      default: return widget.order.status;
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actions = widget.order.status == 'pending' ? ['Accept', 'Reject'] :
                    widget.order.status == 'preparing' ? ['Mark as Ready'] :
                    widget.order.status == 'ready' ? ['Start Delivery'] :
                    widget.order.status == 'delivering' ? ['Mark as Delivered'] : [];

    return Scaffold(
      appBar: AppBar(
        title: Text('طلب ${widget.order.getFormattedOrderNumber()}'),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        actions: [
          // ✅ زر طباعة فردي في صفحة التفاصيل
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () async {
              await PrintService.printDeliveryOrderReceipt(widget.order);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم إرسال الطلب للطباعة'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
            tooltip: 'طباعة الطلب',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('معلومات العميل', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _buildInfoRow('رقم الهاتف', widget.order.phone),
                    _buildInfoRow('العنوان', widget.order.address),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('معلومات الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _buildInfoRow('السعر', CurrencyUtils.format(widget.order.totalPrice)),
                    _buildInfoRow('طريقة الدفع', widget.order.paymentMethod == 'cash' ? 'الدفع عند الاستلام' : 'أونلاين'),
                    
                    // ✅ طريقة الدفع - عرض محسن
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.order.paymentMethod == 'cash' ? Icons.money : Icons.credit_card,
                            color: Colors.deepOrange,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'طريقة الدفع',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                                Text(
                                  _getPaymentMethodName(widget.order.paymentMethod),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          if (widget.order.paymentStatus == 'completed')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'مدفوع',
                                style: TextStyle(color: Colors.green, fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                    ),
                    
                    // ✅ عرض المنتجات (أسماء الوجبات)
                    const SizedBox(height: 16),
                    const Divider(),
                    const Text('المنتجات', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...widget.order.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item['quantity']} × ${item['name']}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Text(
                            CurrencyUtils.format((item['price'] as num).toDouble() * (item['quantity'] as int)),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    )),
                    const Divider(),
                    
                    if (widget.order.scheduledTime != null)
                      _buildInfoRow(
                        'وقت التوصيل',
                        '${widget.order.scheduledTime!.day}/${widget.order.scheduledTime!.month}/${widget.order.scheduledTime!.year} الساعة ${widget.order.scheduledTime!.hour}:${widget.order.scheduledTime!.minute}',
                      ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            
            if (actions.isNotEmpty)
              Row(
                children: actions.map((action) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _updateStatus(_getNextStatus(action)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: action == 'Reject' ? Colors.red : Colors.deepOrange,
                      ),
                      child: Text(action),
                    ),
                  ),
                )).toList(),
              ),
          ],
        ),
      ),
    );
  }
}