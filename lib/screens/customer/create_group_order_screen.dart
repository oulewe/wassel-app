import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ✅ أضف هذا السطر
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/group_order_provider.dart';

class CreateGroupOrderScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  
  const CreateGroupOrderScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<CreateGroupOrderScreen> createState() => _CreateGroupOrderScreenState();
}

class _CreateGroupOrderScreenState extends State<CreateGroupOrderScreen> {
  String? _sessionCode;
  bool _isCreating = false;

  void _copyToClipboard() {
    if (_sessionCode != null) {
      Clipboard.setData(ClipboardData(text: _sessionCode!));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نسخ الرمز')),
      );
    }
  }

  void _shareCode() {
    if (_sessionCode != null) {
      // سيتم إضافة المشاركة لاحقاً
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم مشاركة الرمز')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلب جماعي'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.group_add, size: 80, color: Colors.deepOrange),
            const SizedBox(height: 24),
            Text(
              'طلب جماعي من \${widget.restaurantName}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'شارك الرمز مع أصدقائك ليضيفوا طلباتهم',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (_sessionCode != null)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('رمز الجلسة:', style: TextStyle(fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(
                        _sessionCode!,
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 4),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _copyToClipboard,
                              icon: const Icon(Icons.copy),
                              label: const Text('نسخ'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _shareCode,
                              icon: const Icon(Icons.share),
                              label: const Text('مشاركة'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            if (_sessionCode == null)
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isCreating ? null : () async {
                    setState(() => _isCreating = true);
                    final provider = context.read<GroupOrderProvider>();
                    final code = await provider.createGroupOrder(
                      hostUserId: user!.id,
                      restaurantId: widget.restaurantId,
                    );
                    setState(() {
                      _sessionCode = code;
                      _isCreating = false;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isCreating
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('إنشاء طلب جماعي', style: TextStyle(fontSize: 18)),
                ),
              ),
            if (_sessionCode != null)
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('الذهاب للطلب', style: TextStyle(fontSize: 18)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
