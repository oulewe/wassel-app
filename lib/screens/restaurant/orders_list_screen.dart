import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:wassel_app/providers/restaurant_order_provider.dart';
import 'package:wassel_app/providers/takeaway_provider.dart';
import 'package:wassel_app/screens/restaurant/order_detail_screen.dart';
import 'package:wassel_app/screens/restaurant/statistics_screen.dart';
import 'package:wassel_app/screens/restaurant/menu_management_screen.dart';
import 'package:wassel_app/screens/restaurant/takeaway_orders_screen.dart';
import 'package:wassel_app/screens/restaurant/notifications_screen.dart'; // ✅ أضف هذا
import 'package:wassel_app/widgets/order_card.dart';
import 'package:wassel_app/services/route_optimization_service.dart';
import 'package:wassel_app/services/print_service.dart';
import 'package:wassel_app/screens/driver/optimized_route_screen.dart';

class RestaurantOrdersScreen extends StatefulWidget {
  const RestaurantOrdersScreen({super.key});

  @override
  State<RestaurantOrdersScreen> createState() => _RestaurantOrdersScreenState();
}

class _RestaurantOrdersScreenState extends State<RestaurantOrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _restaurantId;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _getRestaurantId();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _getRestaurantId() async {
    print('========== 🔍 بدء جلب بيانات المطعم ==========');
    final user = Supabase.instance.client.auth.currentUser;
    print('👤 مستخدم المطعم: ${user?.id}');
    
    if (user != null) {
      final response = await Supabase.instance.client
          .from('restaurants')
          .select('id, name')
          .eq('user_id', user.id)
          .single();
      
      _restaurantId = response['id'];
      print('🏪 مطعم: ${response['name']} (${response['id']})');
      
      if (mounted && _restaurantId != null) {
        final provider = context.read<RestaurantOrderProvider>();
        print('🔄 جلب الطلبات للمطعم: $_restaurantId');
        await provider.fetchRestaurantOrders(_restaurantId!);
        
        final takeawayProvider = context.read<TakeawayProvider>();
        await takeawayProvider.fetchTakeawayOrders(_restaurantId!);
      }
    } else {
      print('❌ لا يوجد مستخدم مسجل دخول');
    }
    print('==============================================');
    
    if (mounted) {
      setState(() => _isInitializing = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // ✅ دالة طباعة الطلبات في التبويب الحالي
  Future<void> _printCurrentTabOrders() async {
    final provider = context.read<RestaurantOrderProvider>();
    final takeawayProvider = context.read<TakeawayProvider>();
    
    List orders;
    switch (_tabController.index) {
      case 0:
        orders = provider.pendingOrders;
        break;
      case 1:
        orders = provider.activeOrders;
        break;
      case 2:
        orders = provider.completedOrders;
        break;
      case 3:
        orders = takeawayProvider.orders;
        break;
      default:
        orders = [];
    }
    
    if (orders.isEmpty) {
      _showSnackBar('لا توجد طلبات للطباعة');
      return;
    }
    
    for (var order in orders) {
      if (_tabController.index == 3) {
        await PrintService.printTakeawayOrderReceipt(order);
      } else {
        await PrintService.printDeliveryOrderReceipt(order);
      }
    }
    
    _showSnackBar('تم إرسال ${orders.length} طلب للطباعة');
  }

  Future<void> _showGroupOrdersDialog() async {
    final provider = context.read<RestaurantOrderProvider>();
    final pendingOrders = provider.pendingOrders;
    
    if (pendingOrders.isEmpty) {
      _showSnackBar('لا توجد طلبات معلقة للتجميع');
      return;
    }
    
    final routeService = RouteOptimizationService();
    final ordersWithLocation = await routeService.getPendingOrdersWithLocation(_restaurantId!);
    
    if (ordersWithLocation.isEmpty) {
      _showSnackBar('لا توجد طلبات للتجميع');
      return;
    }
    
    final groups = RouteOptimizationService.groupOrdersByProximity(ordersWithLocation, 500);
    
    if (groups.isEmpty) {
      _showSnackBar('لا توجد طلبات متقاربة للتجميع');
      return;
    }
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تجميع الطلبات'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              Text('تم العثور على ${groups.length} مجموعة طلبات متقاربة'),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index]!;
                    return Card(
                      margin: const EdgeInsets.all(8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.deepOrange,
                          child: Text('${index + 1}'),
                        ),
                        title: Text('مجموعة ${index + 1}'),
                        subtitle: Text('${group.length} طلب'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () async {
                          Navigator.pop(dialogContext);
                          
                          final groupCode = await routeService.createOrderGroup(
                            group,
                            'منطقة ${index + 1}',
                          );
                          
                          if (groupCode != null && mounted) {
                            final points = group.map((o) => LatLng(o['latitude'], o['longitude'])).toList();
                            final startPoint = const LatLng(18.0837, -15.9729);
                            
                            _showSnackBar('تم تجميع ${group.length} طلب بنجاح', isError: false);
                            
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OptimizedRouteScreen(
                                  orders: group,
                                  startPoint: startPoint,
                                ),
                              ),
                            );
                          } else {
                            _showSnackBar('فشل في تجميع الطلبات', isError: true);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('orders'.tr()),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        actions: [
          // ✅ زر الإشعارات (جديد)
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
            tooltip: 'الإشعارات',
          ),
          // ✅ زر الطباعة
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printCurrentTabOrders(),
            tooltip: 'طباعة',
          ),
          IconButton(
            icon: const Icon(Icons.merge_type),
            onPressed: _showGroupOrdersDialog,
            tooltip: 'تجميع الطلبات',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              print('🔄 تحديث يدوي للطلبات');
              final provider = context.read<RestaurantOrderProvider>();
              if (_restaurantId != null) {
                await provider.fetchRestaurantOrders(_restaurantId!);
                final takeawayProvider = context.read<TakeawayProvider>();
                await takeawayProvider.fetchTakeawayOrders(_restaurantId!);
              } else {
                await provider.fetchOrders();
              }
            },
            tooltip: 'تحديث',
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatisticsScreen())),
            tooltip: 'الإحصائيات',
          ),
          IconButton(
            icon: const Icon(Icons.restaurant_menu),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MenuManagementScreen())),
            tooltip: 'قائمة الطعام',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'جديدة'),
            Tab(text: 'نشطة'),
            Tab(text: 'مكتملة'),
            Tab(text: 'استلام مباشر'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrdersList((provider) => provider.pendingOrders),
          _buildOrdersList((provider) => provider.activeOrders),
          _buildOrdersList((provider) => provider.completedOrders),
          _buildTakeawayOrdersView(),
        ],
      ),
    );
  }

  Widget _buildOrdersList(List Function(RestaurantOrderProvider) getOrders) {
    return Consumer<RestaurantOrderProvider>(
      builder: (context, provider, child) {
        final orders = getOrders(provider);
        
        if (provider.isLoading && provider.orders.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (orders.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_bag, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text('لا توجد طلبات حالياً'),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            if (_restaurantId != null) {
              await provider.fetchRestaurantOrders(_restaurantId!);
            } else {
              await provider.fetchOrders();
            }
          },
          child: ListView.builder(
            itemCount: orders.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final order = orders[index];
              return OrderCard(
                order: order,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RestaurantOrderDetailScreen(order: order),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTakeawayOrdersView() {
    if (_restaurantId == null) {
      return const Center(child: CircularProgressIndicator());
    }
    
    return TakeawayOrdersScreen(restaurantId: _restaurantId!);
  }
}