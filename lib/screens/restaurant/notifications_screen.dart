import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/screens/customer/chat_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _subscribeToNotifications();
  }

  Future<void> _loadNotifications() async {
    final restaurant = supabase.auth.currentUser;
    if (restaurant == null) return;

    final restaurantData = await supabase
        .from('restaurants')
        .select('id')
        .eq('user_id', restaurant.id)
        .maybeSingle();
    
    if (restaurantData == null) {
      setState(() => _isLoading = false);
      return;
    }
    
    final restaurantId = restaurantData['id'];

    final response = await supabase
        .from('notifications')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);

    setState(() {
      _notifications = List<Map<String, dynamic>>.from(response);
      _isLoading = false;
    });
  }

  void _subscribeToNotifications() {
    final restaurant = supabase.auth.currentUser;
    if (restaurant == null) return;

    supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .listen((data) {
          if (mounted) {
            setState(() {
              _notifications = data;
            });
          }
        });
  }

  Future<void> _markAsRead(String id) async {
    await supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', id);
    
    _loadNotifications();
  }

  // ✅ دالة للرد على العميل
  void _replyToCustomer(Map<String, dynamic> notification) async {
    final orderId = notification['order_id'];
    final customerId = await _getCustomerIdFromOrder(orderId);
    
    if (customerId == null) return;
    
    final TextEditingController replyController = TextEditingController();
    
    final replyText = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الرد على العميل'),
        content: TextField(
          controller: replyController,
          decoration: const InputDecoration(
            hintText: 'اكتب ردك...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, replyController.text);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
    
    if (replyText != null && replyText.isNotEmpty) {
      await _sendReply(orderId, customerId, replyText);
      await _markAsRead(notification['id']);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال الرد بنجاح'), backgroundColor: Colors.green),
        );
      }
    }
  }

  // ✅ جلب معرف العميل من الطلب
  Future<String?> _getCustomerIdFromOrder(String orderId) async {
    try {
      final response = await supabase
          .from('orders')
          .select('user_id')
          .eq('id', orderId)
          .maybeSingle();
      
      return response?['user_id']?.toString();
    } catch (e) {
      print('Error getting customer id: $e');
      return null;
    }
  }

  // ✅ إرسال الرد
  Future<void> _sendReply(String orderId, String customerId, String message) async {
    final restaurant = supabase.auth.currentUser;
    if (restaurant == null) return;
    
    final restaurantData = await supabase
        .from('restaurants')
        .select('name')
        .eq('user_id', restaurant.id)
        .maybeSingle();
    
    final restaurantName = restaurantData?['name'] ?? 'المطعم';
    
    await supabase.from('chat_messages').insert({
      'order_id': orderId,
      'sender_id': restaurant.id,
      'receiver_id': customerId,
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
      'is_read': false,
    });
    
    await supabase.from('notifications').insert({
      'restaurant_id': customerId,
      'order_id': orderId,
      'title': 'رد من $restaurantName',
      'message': message.length > 50 ? '${message.substring(0, 50)}...' : message,
      'type': 'chat_reply',
      'created_at': DateTime.now().toIso8601String(),
      'is_read': false,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.checklist),
            onPressed: () async {
              for (var notification in _notifications) {
                if (notification['is_read'] == false) {
                  await _markAsRead(notification['id']);
                }
              }
            },
            tooltip: 'تحديد الكل كمقروء',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد إشعارات'),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final notification = _notifications[index];
                    final isChat = notification['type'] == 'chat';
                    
                    return Card(
                      margin: const EdgeInsets.all(8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isChat 
                              ? Colors.deepOrange.withOpacity(0.1)
                              : Colors.green.withOpacity(0.1),
                          child: Icon(
                            isChat ? Icons.chat : Icons.notifications,
                            color: isChat ? Colors.deepOrange : Colors.green,
                          ),
                        ),
                        title: Text(
                          notification['title'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(notification['message']),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isChat)
                              IconButton(
                                icon: const Icon(Icons.reply, color: Colors.deepOrange),
                                onPressed: () => _replyToCustomer(notification),
                                tooltip: 'رد',
                              ),
                            if (notification['is_read'] == false)
                              Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        onTap: () => _markAsRead(notification['id']),
                      ),
                    );
                  },
                ),
    );
  }
}