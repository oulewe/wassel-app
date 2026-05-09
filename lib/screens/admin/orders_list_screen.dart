import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/admin_provider.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class OrdersListScreen extends StatelessWidget {
  const OrdersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminProvider>(context);

    return RefreshIndicator(
      onRefresh: () => provider.fetchOrders(),
      child: provider.isLoading && provider.orders.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : provider.orders.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد طلبات', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: provider.orders.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final order = provider.orders[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: order.getStatusColor().withOpacity(0.2),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: order.getStatusColor(),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          'طلب #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          order.userName ?? 'عميل',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: SizedBox(
                          width: 100,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyUtils.format(order.totalPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: order.getStatusColor().withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  order.getStatusText(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: order.getStatusColor(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        onTap: () {
                          // يمكن إضافة تفاصيل الطلب هنا
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('تفاصيل الطلب #${order.id.substring(0, 8)}'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('المبلغ: ${CurrencyUtils.format(order.totalPrice)}'),
                                  const SizedBox(height: 8),
                                  Text('الحالة: ${order.getStatusText()}'),
                                  const SizedBox(height: 8),
                                  Text('تاريخ الطلب: ${_formatDate(order.createdAt)}'),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('إغلاق'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}