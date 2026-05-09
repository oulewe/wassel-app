import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/providers/admin_provider.dart';
import 'package:wassel_app/screens/admin/restaurants_list_screen.dart';
import 'package:wassel_app/screens/admin/users_list_screen.dart';
import 'package:wassel_app/screens/admin/orders_list_screen.dart';
import 'package:wassel_app/screens/admin/admin_statistics_screen.dart';
import 'package:wassel_app/widgets/stat_card.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  bool _isInitializing = true;

  final List<Widget> _screens = [
    const _DashboardContent(),
    const RestaurantsListScreen(),
    const UsersListScreen(),
    const OrdersListScreen(),
  ];

  final List<String> _titles = [
    'الرئيسية',
    'المطاعم',
    'المستخدمين',
    'الطلبات',
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          final provider = context.read<AdminProvider>();
          _loadData(provider);
        } catch (e) {
          print('خطأ في الوصول إلى AdminProvider: $e');
          setState(() => _isInitializing = false);
        }
      }
    });
  }

  Future<void> _loadData(AdminProvider provider) async {
    try {
      await Future.wait([
        provider.fetchRestaurants(),
        provider.fetchUsers(),
        provider.fetchOrders(),
      ]);
    } catch (e) {
      print('خطأ في تحميل البيانات: $e');
    } finally {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      context.watch<AdminProvider>();
    } catch (e) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('خطأ'),
          backgroundColor: Colors.deepPurple,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'حدث خطأ في تحميل البيانات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'يرجى تسجيل الخروج ثم إعادة الدخول',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isInitializing) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('لوحة التحكم'),
          backgroundColor: Colors.deepPurple,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        actions: [
          // ✅ زر الإحصائيات
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminStatisticsScreen()),
            ),
            tooltip: 'الإحصائيات',
          ),
          // زر التحديث
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshData(),
            tooltip: 'تحديث',
          ),
          // زر تسجيل الخروج
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.deepPurple),
              child: Text(
                'القائمة الرئيسية',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('لوحة التحكم'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 0;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.restaurant),
              title: const Text('المطاعم'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 1;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('المستخدمين'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 2;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: const Text('الطلبات'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 3;
                });
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
              onTap: () async {
                await Supabase.instance.client.auth.signOut();
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/login');
                }
              },
            ),
          ],
        ),
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.restaurant), label: 'المطاعم'),
          NavigationDestination(icon: Icon(Icons.people), label: 'المستخدمين'),
          NavigationDestination(icon: Icon(Icons.shopping_bag), label: 'الطلبات'),
        ],
      ),
    );
  }

  Future<void> _refreshData() async {
    try {
      final provider = context.read<AdminProvider>();
      await Future.wait([
        provider.fetchRestaurants(),
        provider.fetchUsers(),
        provider.fetchOrders(),
      ]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث البيانات بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في التحديث: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent();

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              provider.fetchRestaurants(),
              provider.fetchUsers(),
              provider.fetchOrders(),
            ]);
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'المطاعم',
                        value: '${provider.totalRestaurants}',
                        icon: Icons.restaurant,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'المستخدمين',
                        value: '${provider.totalUsers}',
                        icon: Icons.people,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'الطلبات',
                        value: '${provider.totalOrders}',
                        icon: Icons.shopping_bag,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'الإيرادات',
                        value: CurrencyUtils.format(provider.totalRevenue),
                        icon: Icons.attach_money,
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'أحدث الطلبات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (provider.orders.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text('لا توجد طلبات'),
                            ),
                          )
                        else
                          ...provider.orders.take(5).map((order) => ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _getStatusColor(order.status),
                                  radius: 20,
                                  child: Text(
                                    order.id.substring(0, 2).toUpperCase(),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                title: Text('طلب #${order.id.substring(0, 8)}'),
                                subtitle: Text('${order.userName ?? 'عميل'}'),
                                trailing: Text(
                                  CurrencyUtils.format(order.totalPrice),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onTap: () {
                                  // يمكن إضافة تفاصيل الطلب هنا
                                },
                              )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'preparing':
        return Colors.blue;
      case 'ready':
        return Colors.green;
      case 'delivering':
        return Colors.purple;
      case 'delivered':
        return Colors.teal;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}