import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:wassel_app/models/restaurant_order_model.dart';
import 'package:wassel_app/utils/currency_utils.dart';
import 'package:wassel_app/services/print_service.dart';

class OrderCard extends StatelessWidget {
  final RestaurantOrderModel order;
  final VoidCallback onTap;

  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // رقم الطلب مترجم ومنسق
                  Expanded(
                    child: Text(
                      '${'order_id'.tr()} ${order.getFormattedOrderNumber()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  // ✅ زر طباعة فردي
                  IconButton(
                    icon: const Icon(Icons.print, size: 20, color: Colors.deepOrange),
                    onPressed: () async {
                      await PrintService.printDeliveryOrderReceipt(order);
                      if (context.mounted) {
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
                  // حالة الطلب
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: order.getStatusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getTranslatedStatus(order.getStatusText()),
                      style: TextStyle(
                        color: order.getStatusColor(),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // السعر الإجمالي مترجم
              Row(
                children: [
                  Icon(
                    Icons.attach_money,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${'total_price'.tr()}:',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.getFormattedPrice(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.deepPurple,
                    ),
                  ),
                ],
              ),
              // ✅ إضافة معلومات إضافية إذا وجدت (عدد العناصر)
              if (order.itemsCount != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${'items'.tr()}:',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${order.itemsCount}',
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // دالة مساعدة لترجمة حالة الطلب
  String _getTranslatedStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'pending'.tr();
      case 'preparing':
        return 'preparing'.tr();
      case 'ready':
        return 'ready'.tr();
      case 'delivering':
        return 'delivering'.tr();
      case 'delivered':
        return 'delivered'.tr();
      case 'cancelled':
        return 'cancelled'.tr();
      default:
        return status;
    }
  }
}