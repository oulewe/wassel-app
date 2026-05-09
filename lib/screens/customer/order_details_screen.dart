import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/models/order_model.dart';
import 'package:wassel_app/providers/order_provider.dart';
import 'package:wassel_app/screens/customer/track_order_screen.dart';
import 'package:wassel_app/screens/customer/chat_screen.dart'; // ✅ أضف هذا
import 'package:wassel_app/utils/currency_utils.dart';

class OrderDetailsScreen extends StatelessWidget {
  final OrderModel order;
  const OrderDetailsScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('طلب #${order.id.substring(0, 8)}'),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        actions: [
          // ✅ زر المحادثة
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    restaurantId: order.restaurantId,
                    restaurantName: order.restaurantName ?? 'المطعم',
                    orderId: order.id,
                  ),
                ),
              );
            },
            tooltip: 'محادثة',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('حالة الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: order.getStatusColor().withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Icon(order.getStatusIcon(), size: 18, color: order.getStatusColor()),
                              const SizedBox(width: 6),
                              Text(order.getStatusText(), style: TextStyle(fontSize: 14, color: order.getStatusColor(), fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildProgressIndicator(context),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('معلومات الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildInfoRow('رقم الطلب', '#${order.id.substring(0, 8)}'),
                    _buildInfoRow('التاريخ', _formatDate(order.createdAt)),
                    _buildInfoRow('طريقة الدفع', order.paymentMethod == 'cash' ? 'الدفع عند الاستلام' : (order.paymentMethod == 'orange' ? 'Orange Money' : (order.paymentMethod ?? 'غير محدد'))),
                    _buildInfoRow('رقم الهاتف', order.phone ?? 'غير متوفر'),
                    _buildInfoRow('العنوان', order.address),
                    _buildInfoRow('السعر', CurrencyUtils.format(order.totalPrice)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('المنتجات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: order.items.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final item = order.items[index];
                        final String itemName = _getItemName(item);
                        final double itemPrice = _getItemPrice(item);
                        final int itemQuantity = _getItemQuantity(item);
                        final double itemTotal = itemPrice * itemQuantity;
                        
                        return Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(color: Colors.deepOrange.shade50, borderRadius: BorderRadius.circular(8)),
                              child: Center(child: Text('$itemQuantity', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange.shade700))),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(itemName, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
                                  Text('$itemPrice MRU', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                  Text('الكمية: $itemQuantity', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                ],
                              ),
                            ),
                            Text('${itemTotal.toStringAsFixed(2)} MRU', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        );
                      },
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الإجمالي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text(CurrencyUtils.format(order.totalPrice), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TrackOrderScreen(
                        orderId: order.id,
                        restaurantLat: 18.0837,
                        restaurantLng: -15.9729,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.map),
                label: const Text('تتبع الطلب'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            if (order.status == 'pending')
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => _showCancelDialog(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إلغاء الطلب', style: TextStyle(color: Colors.red)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getItemName(dynamic item) {
    try {
      if (item is Map) {
        return item['name']?.toString() ?? item['item_name']?.toString() ?? 'غير معروف';
      }
      return item.name ?? 'غير معروف';
    } catch (e) {
      return 'غير معروف';
    }
  }

  double _getItemPrice(dynamic item) {
    try {
      if (item is Map) {
        final price = item['price'] ?? item['item_price'] ?? 0;
        return double.tryParse(price.toString()) ?? 0;
      }
      return item.price?.toDouble() ?? 0;
    } catch (e) {
      return 0;
    }
  }

  int _getItemQuantity(dynamic item) {
    try {
      if (item is Map) {
        final quantity = item['quantity'] ?? item['qty'] ?? item['count'] ?? 1;
        return int.tryParse(quantity.toString()) ?? 1;
      }
      return item.quantity?.toInt() ?? 1;
    } catch (e) {
      return 1;
    }
  }

  Widget _buildProgressIndicator(BuildContext context) {
    final statuses = ['pending', 'preparing', 'ready', 'delivering', 'delivered'];
    final currentIndex = statuses.indexOf(order.status);
    
    if (order.status == 'cancelled') {
      return Column(
        children: [
          Container(height: 4, decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          const Text('الطلب ملغي', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: List.generate(statuses.length, (index) {
            final isActive = index <= currentIndex;
            return Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: isActive ? Colors.deepOrange : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatusStep('تم الطلب', currentIndex >= 0),
            _buildStatusStep('تحضير', currentIndex >= 1),
            _buildStatusStep('جاهز', currentIndex >= 2),
            _buildStatusStep('توصيل', currentIndex >= 3),
            _buildStatusStep('تم التوصيل', currentIndex >= 4),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusStep(String label, bool isActive) {
    return Column(
      children: [
        Icon(isActive ? Icons.check_circle : Icons.circle, size: 12, color: isActive ? Colors.deepOrange : Colors.grey.shade300),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, color: isActive ? Colors.deepOrange : Colors.grey.shade500, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600]))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: const Text('هل أنت متأكد من إلغاء هذا الطلب؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لا')),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final orderProvider = Provider.of<OrderProvider>(context, listen: false);
              try {
                await orderProvider.cancelOrder(order.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إلغاء الطلب بنجاح'), backgroundColor: Colors.green));
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('نعم', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}