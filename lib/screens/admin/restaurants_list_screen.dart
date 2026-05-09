import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:wassel_app/providers/admin_provider.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class RestaurantsListScreen extends StatelessWidget {
  const RestaurantsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminProvider>(context);

    return RefreshIndicator(
      onRefresh: () => provider.fetchRestaurants(),
      child: provider.isLoading && provider.restaurants.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : provider.restaurants.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.restaurant_outlined, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد مطاعم', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: provider.restaurants.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final restaurant = provider.restaurants[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: restaurant.imageUrl ?? '',
                            width: 55,
                            height: 55,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 55,
                              height: 55,
                              color: Colors.grey[200],
                              child: const Icon(Icons.restaurant, color: Colors.grey),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              width: 55,
                              height: 55,
                              color: Colors.grey[200],
                              child: const Icon(Icons.restaurant, color: Colors.grey),
                            ),
                          ),
                        ),
                        title: Text(
                          restaurant.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.category, size: 14, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(
                                  restaurant.category ?? 'غير مصنف',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                            if (restaurant.rating != null) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(Icons.star, size: 14, color: Colors.amber[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    restaurant.rating!.toStringAsFixed(1),
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ],
                            if (restaurant.isOpen != null) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    restaurant.isOpen! ? Icons.check_circle : Icons.cancel,
                                    size: 14,
                                    color: restaurant.isOpen! ? Colors.green : Colors.red,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    restaurant.isOpen! ? 'مفتوح' : 'مغلق',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: restaurant.isOpen! ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // زر عرض التفاصيل
                            IconButton(
                              icon: const Icon(Icons.info_outline, color: Colors.blue),
                              onPressed: () => _showRestaurantDetails(context, restaurant),
                              tooltip: 'تفاصيل',
                            ),
                            // زر الحذف
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDelete(context, restaurant.id),
                              tooltip: 'حذف',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف مطعم'),
        content: const Text('هل أنت متأكد من حذف هذا المطعم؟'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              final provider = Provider.of<AdminProvider>(context, listen: false);
              await provider.deleteRestaurant(id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم حذف المطعم بنجاح'),
                    backgroundColor: Colors.green,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showRestaurantDetails(BuildContext context, dynamic restaurant) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(restaurant.name),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (restaurant.imageUrl != null && restaurant.imageUrl!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: restaurant.imageUrl!,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      height: 150,
                      color: Colors.grey[200],
                      child: const Icon(Icons.restaurant, size: 50),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              _buildDetailRow('التصنيف', restaurant.category ?? 'غير مصنف'),
              if (restaurant.phone != null)
                _buildDetailRow('الهاتف', restaurant.phone!),
              if (restaurant.location != null)
                _buildDetailRow('الموقع', restaurant.location!),
              if (restaurant.address != null)
                _buildDetailRow('العنوان', restaurant.address!),
              _buildDetailRow(
                'الحالة',
                restaurant.isOpen == true ? 'مفتوح' : 'مغلق',
                color: restaurant.isOpen == true ? Colors.green : Colors.red,
              ),
              if (restaurant.rating != null)
                _buildDetailRow('التقييم', restaurant.rating!.toStringAsFixed(1)),
              if (restaurant.deliveryFee != null)
                _buildDetailRow('رسوم التوصيل', CurrencyUtils.format(restaurant.deliveryFee!)),
              if (restaurant.minOrderAmount != null)
                _buildDetailRow('الحد الأدنى', CurrencyUtils.format(restaurant.minOrderAmount!)),
              _buildDetailRow('تاريخ التسجيل', _formatDate(restaurant.createdAt)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: color != null ? TextStyle(color: color) : null,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}