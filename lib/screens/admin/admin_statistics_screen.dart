import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class AdminStatisticsScreen extends StatefulWidget {
  const AdminStatisticsScreen({super.key});

  @override
  State<AdminStatisticsScreen> createState() => _AdminStatisticsScreenState();
}

class _AdminStatisticsScreenState extends State<AdminStatisticsScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  
  int _totalRestaurants = 0;
  int _totalUsers = 0;
  int _totalOrders = 0;
  double _totalRevenue = 0;
  List<Map<String, dynamic>> _topRestaurants = [];

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    
    try {
      final restaurants = await supabase.from('restaurants').select();
      _totalRestaurants = restaurants.length;
      
      final users = await supabase.from('profiles').select();
      _totalUsers = users.length;
      
      final orders = await supabase.from('orders').select();
      _totalOrders = orders.length;
      
      _totalRevenue = orders
          .where((o) => o['status'] == 'delivered')
          .fold(0.0, (sum, o) => sum + ((o['total_price'] as num?)?.toDouble() ?? 0));
      
      await _loadTopRestaurants();
      
    } catch (e) {
      print('Error loading admin statistics: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTopRestaurants() async {
    try {
      final response = await supabase
          .from('orders')
          .select('restaurant_id, total_price')
          .eq('status', 'delivered');
      
      Map<String, double> restaurantRevenue = {};
      for (var order in response) {
        final id = order['restaurant_id']?.toString();
        if (id != null) {
          final price = (order['total_price'] as num?)?.toDouble() ?? 0;
          restaurantRevenue[id] = (restaurantRevenue[id] ?? 0) + price;
        }
      }
      
      _topRestaurants.clear();
      
      for (var entry in restaurantRevenue.entries) {
        try {
          final restaurant = await supabase
              .from('restaurants')
              .select('name')
              .eq('id', entry.key)
              .maybeSingle();
          
          if (restaurant != null) {
            _topRestaurants.add({
              'name': restaurant['name'] ?? 'مطعم غير معروف',
              'revenue': entry.value,
            });
          }
        } catch (e) {
          print('Error fetching restaurant ${entry.key}: $e');
        }
      }
      
      _topRestaurants.sort((a, b) => (b['revenue'] as double).compareTo(a['revenue'] as double));
      _topRestaurants = _topRestaurants.take(5).toList();
      
    } catch (e) {
      print('Error loading top restaurants: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('إحصائيات عامة'), backgroundColor: Colors.deepPurple),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('إحصائيات عامة'),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh), 
            onPressed: _loadStatistics,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _buildStatCard('المطاعم', _totalRestaurants.toString(), Icons.restaurant, Colors.blue),
                const SizedBox(width: 12),
                _buildStatCard('المستخدمين', _totalUsers.toString(), Icons.people, Colors.green),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatCard('الطلبات', _totalOrders.toString(), Icons.shopping_bag, Colors.orange),
                const SizedBox(width: 12),
                _buildStatCard('الإيرادات', CurrencyUtils.format(_totalRevenue), Icons.attach_money, Colors.purple),
              ],
            ),
            const SizedBox(height: 24),
            
            // ✅ رسم بياني بسيط للإيرادات الشهرية
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('الإيرادات الشهرية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: _buildBarChart(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // ✅ قائمة أكثر المطاعم مبيعاً
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('أكثر المطاعم مبيعاً', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_topRestaurants.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text('لا توجد بيانات كافية'),
                        ),
                      )
                    else
                      ..._topRestaurants.asMap().entries.map((entry) {
                        final index = entry.key + 1;
                        final restaurant = entry.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Center(
                                  child: Text(
                                    '$index',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepPurple,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  restaurant['name'],
                                  style: const TextStyle(fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                CurrencyUtils.format(restaurant['revenue']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ رسم بياني بسيط
  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _getMaxMonthlyRevenue(),
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو'];
                if (value.toInt() >= 0 && value.toInt() < months.length) {
                  return Text(months[value.toInt()], style: const TextStyle(fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 45,
              getTitlesWidget: (value, meta) {
                // ✅ استخدام format مباشر بدون formatShort
                if (value >= 1000) {
                  return Text('${(value / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10));
                }
                return Text(value.toInt().toString(), style: const TextStyle(fontSize: 10));
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: _getBarGroups(),
        gridData: FlGridData(show: true),
      ),
    );
  }

  double _getMaxMonthlyRevenue() {
    final monthlyData = [1200, 1900, 1500, 2200, 2800, 3500];
    if (monthlyData.isEmpty) return 1000;
    return (monthlyData.reduce((a, b) => a > b ? a : b).toDouble() + 500);
  }

  List<BarChartGroupData> _getBarGroups() {
    // ✅ بيانات تجريبية - يمكن استبدالها ببيانات حقيقية من قاعدة البيانات
    final monthlyData = [1200.0, 1900.0, 1500.0, 2200.0, 2800.0, 3500.0];
    
    return List.generate(monthlyData.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: monthlyData[i], // ✅ الآن من النوع double
            color: Colors.deepPurple,
            width: 20,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });
  }
}