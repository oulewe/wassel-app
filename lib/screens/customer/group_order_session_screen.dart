import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/group_order_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/currency_utils.dart';

class GroupOrderSessionScreen extends StatefulWidget {
  final String sessionCode;
  
  const GroupOrderSessionScreen({super.key, required this.sessionCode});

  @override
  State<GroupOrderSessionScreen> createState() => _GroupOrderSessionScreenState();
}

class _GroupOrderSessionScreenState extends State<GroupOrderSessionScreen> {
  String? _userId;
  bool _isHost = false;

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
  }

  Future<void> _getCurrentUser() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      setState(() {
        _userId = user.id;
      });
      await _loadSession();
    }
  }

  Future<void> _loadSession() async {
    final provider = context.read<GroupOrderProvider>();
    await provider.joinGroupOrder(
      sessionCode: widget.sessionCode,
      userId: _userId!,
      userName: '',
    );
    
    if (provider.currentSession?.hostUserId == _userId) {
      setState(() => _isHost = true);
    }
  }

  Future<void> _confirmAndOrder() async {
    final provider = context.read<GroupOrderProvider>();
    final cartProvider = context.read<CartProvider>();
    final orderProvider = context.read<OrderProvider>();
    
    cartProvider.clearCart();
    
    for (var participant in provider.participants) {
      for (var item in participant.items) {
        cartProvider.addItem(item, provider.currentSession!.restaurantId);
      }
    }
    
    await orderProvider.placeOrder(
      items: cartProvider.items,
      totalPrice: provider.totalAmount,
      restaurantId: provider.currentSession!.restaurantId,
      address: '',
      phoneNumber: '',
    );
    
    await provider.closeAndConfirm();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال الطلب بنجاح')),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلب الجماعي'),
        backgroundColor: Colors.deepOrange,
        actions: [
          if (_isHost)
            TextButton.icon(
              onPressed: _confirmAndOrder,
              icon: const Icon(Icons.check_circle, color: Colors.white),
              label: const Text('تأكيد الطلب', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: Consumer<GroupOrderProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.currentSession == null) {
            return const Center(child: Text('الجلسة غير موجودة'));
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.deepOrange.shade50,
                child: Column(
                  children: [
                    Text('رمز الجلسة: \${provider.currentSession!.sessionCode}'),
                    const SizedBox(height: 8),
                    Text('المشاركون: \${provider.participantCount}'),
                    Text('الإجمالي: \${CurrencyUtils.format(provider.totalAmount)}'),
                  ],
                ),
              ),
              
              Expanded(
                child: ListView.builder(
                  itemCount: provider.participants.length,
                  itemBuilder: (context, index) {
                    final participant = provider.participants[index];
                    final isMe = participant.userId == _userId;
                    
                    return Card(
                      margin: const EdgeInsets.all(8),
                      child: ExpansionTile(
                        title: Row(
                          children: [
                            Icon(
                              isMe ? Icons.person : Icons.person_outline,
                              color: isMe ? Colors.deepOrange : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(participant.userName),
                            const Spacer(),
                            if (participant.isReady)
                              const Chip(
                                label: Text('جاهز'),
                                backgroundColor: Colors.green,
                                labelStyle: TextStyle(color: Colors.white),
                              ),
                          ],
                        ),
                        subtitle: Text('المجموع: \${CurrencyUtils.format(participant.subtotal)}'),
                        children: [
                          ...participant.items.map((item) => ListTile(
                            leading: const Icon(Icons.fastfood),
                            title: Text(item['name']),
                            trailing: Text(CurrencyUtils.format(item['price'])),
                          )),
                          if (!participant.isReady && isMe)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: ElevatedButton(
                                onPressed: () => provider.toggleReady(_userId!),
                                child: const Text('أنا جاهز'),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
