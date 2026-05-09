import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/order_provider.dart';
import 'package:wassel_app/screens/customer/order_details_screen.dart';
import 'package:wassel_app/screens/customer/add_review_screen.dart';
import 'package:wassel_app/models/order_model.dart'; // ✅ أضف هذا
import 'package:wassel_app/utils/currency_utils.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().fetchOrders();
    });
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 0) {
      return 'منذ ${difference.inDays} يوم';
    } else if (difference.inHours > 0) {
      return 'منذ ${difference.inHours} ساعة';
    } else if (difference.inMinutes > 0) {
      return 'منذ ${difference.inMinutes} دقيقة';
    } else {
      return 'الآن';
    }
  }

  // ✅ دالة عرض نافذة التقييم
  void _showRatingDialog(OrderModel order) {
    showDialog(
      context: context,
      builder: (context) => AddReviewScreen(
        orderId: order.id,
        restaurantId: order.restaurantId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلباتي'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Consumer<OrderProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (provider.orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('لا توجد طلبات سابقة'),
                ],
              ),
            );
          }
          
          return ListView.builder(
            itemCount: provider.orders.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final order = provider.orders[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: order.getStatusColor(),
                    child: Text(
                      order.status == 'delivered' ? '✓' : '●',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text('طلب #${order.id.substring(0, 8)}'),
                  subtitle: Text('${CurrencyUtils.format(order.totalPrice)} - ${_formatDate(order.createdAt)}'),
                  // ✅ إضافة زر التقييم
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (order.status == 'delivered')
                        IconButton(
                          icon: const Icon(Icons.star_border, color: Colors.amber),
                          onPressed: () => _showRatingDialog(order),
                          tooltip: 'تقييم',
                        ),
                      Chip(
                        label: Text(order.getStatusText()),
                        backgroundColor: order.getStatusColor().withOpacity(0.1),
                        labelStyle: TextStyle(color: order.getStatusColor()),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderDetailsScreen(order: order),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}