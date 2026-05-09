import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../providers/takeaway_provider.dart';
import '../../models/takeaway_order_model.dart';
import '../../services/print_service.dart';
import 'add_takeaway_order_screen.dart';

class TakeawayOrdersScreen extends StatelessWidget {
  final String restaurantId;

  const TakeawayOrdersScreen({super.key, required this.restaurantId});

  // ✅ دالة تنسيق التاريخ والوقت
  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('takeaway_orders'.tr()),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printAllOrders(context),
            tooltip: 'طباعة الكل',
          ),
          IconButton(
            icon: const Icon(Icons.receipt),
            onPressed: () => _printReport(context),
            tooltip: 'print_report'.tr(),
          ),
        ],
      ),
      body: Consumer<TakeawayProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.orders.isEmpty) {
            return Center(child: Text('no_takeaway_orders'.tr()));
          }

          return ListView.builder(
            itemCount: provider.orders.length,
            itemBuilder: (context, index) {
              final order = provider.orders[index];
              return _buildOrderCard(context, order);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addTakeawayOrder(context),
        backgroundColor: Colors.deepOrange,
        icon: const Icon(Icons.add),
        label: Text('new_takeaway_order'.tr()),
      ),
    );
  }

  // ✅ دالة بناء بطاقة الطلب المحسنة
  Widget _buildOrderCard(BuildContext context, TakeawayOrderModel order) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepOrange.withOpacity(0.1),
          child: Icon(order.getPaymentMethodIcon(), color: Colors.deepOrange),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${'order_id'.tr()}: ${order.getFormattedId()}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.print, size: 20, color: Colors.deepOrange),
              onPressed: () async {
                await PrintService.printTakeawayOrderReceipt(order);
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
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            // ✅ السعر
            Row(
              children: [
                Text('${'total'.tr()}: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(order.getFormattedPrice(), style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold)),
              ],
            ),
            // ✅ اسم العميل
            if (order.customerName != null && order.customerName!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('${'customer'.tr()}: ${order.customerName}'),
                  ],
                ),
              ),
            // ✅ رقم هاتف العميل
            if (order.customerPhone != null && order.customerPhone!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    const Icon(Icons.phone, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(order.customerPhone!),
                  ],
                ),
              ),
          ],
        ),
        trailing: Chip(
          label: Text(order.getPaymentMethodDisplayName()),
          backgroundColor: order.paymentMethod == 'cash' 
              ? Colors.grey[200] 
              : Colors.green.withOpacity(0.1),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                Row(
                  children: [
                    const Icon(Icons.shopping_bag, size: 16, color: Colors.deepOrange),
                    const SizedBox(width: 4),
                    Text('items'.tr(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${order.items.length}', style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...order.items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity}x ${item.name}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Text(
                        '${(item.price * item.quantity).toStringAsFixed(2)} MRU',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('total'.tr(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      order.getFormattedPrice(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.deepOrange),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(order.getPaymentMethodIcon(), size: 20, color: Colors.deepOrange),
                      const SizedBox(width: 8),
                      Text('طريقة الدفع:', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Text(order.getPaymentMethodDisplayName()),
                    ],
                  ),
                ),
                if (order.notes != null && order.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.note, size: 16, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(child: Text('ملاحظات: ${order.notes!}')),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${'date'.tr()}: ${_formatDateTime(order.createdAt)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _printAllOrders(BuildContext context) async {
    final provider = Provider.of<TakeawayProvider>(context, listen: false);
    
    if (provider.orders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد طلبات للطباعة')),
      );
      return;
    }
    
    for (var order in provider.orders) {
      await PrintService.printTakeawayOrderReceipt(order);
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم إرسال ${provider.orders.length} طلب للطباعة')),
    );
  }

  void _printReport(BuildContext context) async {
    final provider = Provider.of<TakeawayProvider>(context, listen: false);
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    
    final report = await provider.generateReport(startOfMonth, now);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('print_report'.tr()),
        content: SingleChildScrollView(
          child: Text(report, style: const TextStyle(fontFamily: 'monospace')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('close'.tr()),
          ),
        ],
      ),
    );
  }

  void _addTakeawayOrder(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTakeawayOrderScreen(
          restaurantId: restaurantId,
          restaurantName: 'المطعم',
        ),
      ),
    ).then((_) {
      Provider.of<TakeawayProvider>(context, listen: false)
          .fetchTakeawayOrders(restaurantId);
    });
  }
}