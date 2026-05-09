import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wassel_app/models/menu_item_model.dart';
import 'package:wassel_app/providers/menu_provider.dart';
import 'package:wassel_app/utils/currency_utils.dart'; // ✅ أضف هذا

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  String? _restaurantId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  Future<void> _initScreen() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    
    if (user != null) {
      final restaurantResponse = await supabase
          .from('restaurants')
          .select('id')
          .eq('user_id', user.id)
          .single();
      
      _restaurantId = restaurantResponse['id'];
      
      if (mounted) {
        final menuProvider = context.read<MenuProvider>();
        await menuProvider.init(_restaurantId!);
      }
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Consumer<MenuProvider>(
      builder: (context, menuProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة القائمة'),
            centerTitle: true,
            backgroundColor: Colors.deepOrange,
            actions: [
              IconButton(
                icon: const Icon(Icons.add), 
                onPressed: () => _showAddEditDialog(menuProvider),
              ),
            ],
          ),
          body: _buildBody(menuProvider),
        );
      },
    );
  }

  Widget _buildBody(MenuProvider menuProvider) {
    if (menuProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (menuProvider.menuItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fastfood, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'لا توجد أطباق بعد',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _showAddEditDialog(menuProvider),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
              child: const Text('أضف أول طبق'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: menuProvider.menuItems.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final item = menuProvider.menuItems[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
                child: CachedNetworkImage(
                  imageUrl: item.imageUrl ?? '',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    width: 80,
                    height: 80,
                    color: Colors.grey[200],
                    child: const Icon(Icons.fastfood),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    width: 80,
                    height: 80,
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (item.description != null)
                        Text(
                          item.description!,
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        CurrencyUtils.format(item.price),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      item.isAvailable ? Icons.visibility : Icons.visibility_off,
                      color: item.isAvailable ? Colors.green : Colors.red,
                    ),
                    onPressed: () => menuProvider.toggleAvailability(
                      item.id,
                      !item.isAvailable,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showAddEditDialog(menuProvider, menuItem: item),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _confirmDelete(menuProvider, item),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddEditDialog(MenuProvider menuProvider, {MenuItemModel? menuItem}) {
    final isEditing = menuItem != null;
    final nameController = TextEditingController(text: menuItem?.name ?? '');
    final priceController = TextEditingController(
      text: menuItem?.price.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: menuItem?.description ?? '',
    );
    String? imageUrl = menuItem?.imageUrl;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(isEditing ? 'تعديل طبق' : 'إضافة طبق جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الطبق',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceController,
                    decoration: const InputDecoration(
                      labelText: 'السعر (MRU)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'الوصف',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  if (imageUrl != null)
                    Image.network(
                      imageUrl!,
                      height: 100,
                      width: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 100,
                        width: 100,
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image),
                      ),
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picker = ImagePicker();
                      final pickedFile = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (pickedFile != null) {
                        setStateDialog(() {
                          imageUrl = 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=200&h=200&fit=crop';
                        });
                      }
                    },
                    icon: const Icon(Icons.image),
                    label: const Text('اختر صورة'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (nameController.text.isEmpty || priceController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('يرجى إدخال الاسم والسعر'),
                      ),
                    );
                    return;
                  }

                  try {
                    if (isEditing) {
                      final updatedItem = menuItem!.copyWith(
                        name: nameController.text,
                        price: double.parse(priceController.text),
                        description: descriptionController.text.isEmpty ? null : descriptionController.text,
                        imageUrl: imageUrl,
                      );
                      await menuProvider.updateMenuItem(updatedItem);
                    } else {
                      final newItem = MenuItemModel.forInsert(
                        restaurantId: _restaurantId!,
                        name: nameController.text,
                        price: double.parse(priceController.text),
                        description: descriptionController.text.isEmpty ? null : descriptionController.text,
                        imageUrl: imageUrl,
                        isAvailable: true,
                      );
                      await menuProvider.addMenuItem(newItem);
                    }
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing ? 'تم التعديل بنجاح' : 'تمت الإضافة بنجاح',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('خطأ: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                ),
                child: Text(isEditing ? 'تعديل' : 'إضافة'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(MenuProvider menuProvider, MenuItemModel item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف طبق'),
        content: Text('هل أنت متأكد من حذف "${item.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await menuProvider.deleteMenuItem(item.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم الحذف بنجاح'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('خطأ في الحذف: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}