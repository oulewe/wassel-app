import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/admin_provider.dart';

class UsersListScreen extends StatelessWidget {
  const UsersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminProvider>(context);

    return RefreshIndicator(
      onRefresh: () => provider.fetchUsers(),
      child: provider.isLoading && provider.users.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : provider.users.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد مستخدمين', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: provider.users.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final user = provider.users[index];
                    final isBanned = user.isBanned ?? false;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isBanned ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                          child: Text(
                            _getInitials(user.name ?? user.email ?? 'U'),
                            style: TextStyle(
                              color: isBanned ? Colors.red : Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          user.name ?? 'مستخدم',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            decoration: isBanned ? TextDecoration.lineThrough : null,
                            color: isBanned ? Colors.grey : Colors.black,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            if (user.email != null && user.email!.isNotEmpty)
                              Row(
                                children: [
                                  Icon(Icons.email, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      user.email!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isBanned ? Colors.grey : Colors.grey[600],
                                        decoration: isBanned ? TextDecoration.lineThrough : null,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            if (user.phone != null && user.phone!.isNotEmpty)
                              const SizedBox(height: 2),
                            if (user.phone != null && user.phone!.isNotEmpty)
                              Row(
                                children: [
                                  Icon(Icons.phone, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    user.phone!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isBanned ? Colors.grey : Colors.grey[600],
                                      decoration: isBanned ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                ],
                              ),
                            if (user.role != null && user.role!.isNotEmpty)
                              const SizedBox(height: 2),
                            if (user.role != null && user.role!.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getRoleColor(user.role!).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _getRoleText(user.role!),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: _getRoleColor(user.role!),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // زر عرض التفاصيل
                            IconButton(
                              icon: const Icon(Icons.info_outline, color: Colors.blue),
                              onPressed: () => _showUserDetails(context, user),
                              tooltip: 'تفاصيل',
                            ),
                            // زر حظر/إلغاء الحظر
                            IconButton(
                              icon: Icon(
                                isBanned ? Icons.check_circle : Icons.block,
                                color: isBanned ? Colors.green : Colors.red,
                              ),
                              onPressed: () => _confirmBanToggle(context, user.id, isBanned, provider),
                              tooltip: isBanned ? 'إلغاء الحظر' : 'حظر المستخدم',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'U';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  String _getRoleText(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'مدير';
      case 'restaurant':
        return 'مطعم';
      case 'customer':
        return 'عميل';
      case 'driver':
        return 'مندوب';
      default:
        return role;
    }
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'restaurant':
        return Colors.orange;
      case 'customer':
        return Colors.blue;
      case 'driver':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  void _confirmBanToggle(BuildContext context, String userId, bool isCurrentlyBanned, AdminProvider provider) {
    final action = isCurrentlyBanned ? 'إلغاء الحظر' : 'حظر';
    final message = isCurrentlyBanned 
        ? 'هل أنت متأكد من إلغاء حظر هذا المستخدم؟' 
        : 'هل أنت متأكد من حظر هذا المستخدم؟';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              await provider.toggleUserBan(userId, !isCurrentlyBanned);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isCurrentlyBanned ? 'تم إلغاء حظر المستخدم بنجاح' : 'تم حظر المستخدم بنجاح'),
                    backgroundColor: isCurrentlyBanned ? Colors.green : Colors.red,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: Text(
              action,
              style: TextStyle(color: isCurrentlyBanned ? Colors.green : Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showUserDetails(BuildContext context, dynamic user) {
    final isBanned = user.isBanned ?? false;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: isBanned ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
              child: Text(
                _getInitials(user.name ?? user.email ?? 'U'),
                style: TextStyle(color: isBanned ? Colors.red : Colors.green),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                user.name ?? 'مستخدم',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: isBanned ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('الاسم', user.name ?? 'غير محدد'),
              if (user.email != null && user.email!.isNotEmpty)
                _buildDetailRow('البريد الإلكتروني', user.email!),
              if (user.phone != null && user.phone!.isNotEmpty)
                _buildDetailRow('رقم الهاتف', user.phone!),
              _buildDetailRow('الدور', _getRoleText(user.role ?? 'customer')),
              _buildDetailRow(
                'الحالة',
                isBanned ? 'محظور' : 'نشط',
                color: isBanned ? Colors.red : Colors.green,
              ),
              if (user.createdAt != null)
                _buildDetailRow('تاريخ التسجيل', _formatDate(user.createdAt)),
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
            width: 110,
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