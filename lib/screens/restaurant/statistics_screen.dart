import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final supabase = Supabase.instance.client;
  String? _restaurantId;
  bool _isLoading = true;
  
  double _totalRevenue = 0;
  int _totalOrders = 0;
  int _completedOrders = 0;
  int _cancelledOrders = 0;
  Map<String, double> _dailySales = {};
  List<Map<String, dynamic>> _topItems = [];
  String _selectedPeriod = 'weekly';

  @override
  void initState() {
    super.initState();
    _getRestaurantId();
  }

  Future<void> _getRestaurantId() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final response = await supabase
          .from('restaurants')
          .select('id')
          .eq('user_id', user.id)
          .single();
      _restaurantId = response['id'];
      await _loadStatistics();
    }
  }

  Future<void> _loadStatistics() async {
    if (_restaurantId == null) return;
    setState(() => _isLoading = true);
    try {
      final orders = await supabase
          .from('orders')
          .select('*')
          .eq('restaurant_id', _restaurantId!);
      
      _totalOrders = orders.length;
      _completedOrders = orders.where((o) => o['status'] == 'delivered').length;
      _cancelledOrders = orders.where((o) => o['status'] == 'cancelled').length;
      _totalRevenue = orders
          .where((o) => o['status'] == 'delivered')
          .fold(0.0, (sum, o) => sum + (o['total_price'] as num).toDouble());
      
      await _loadTopItems();
      await _loadDailySales();
    } catch (e) {
      print('Error loading statistics: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTopItems() async {
    final response = await supabase
        .from('orders')
        .select('items')
        .eq('restaurant_id', _restaurantId!)
        .eq('status', 'delivered');
    
    Map<String, int> itemCount = {};
    for (var order in response) {
      final items = order['items'] as List;
      for (var item in items) {
        final name = item['name'];
        final quantity = item['quantity'] as int;
        itemCount[name] = (itemCount[name] ?? 0) + quantity;
      }
    }
    
    _topItems = itemCount.entries
        .map((e) => {'name': e.key, 'count': e.value})
        .toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
    _topItems = _topItems.take(5).toList();
  }

  Future<void> _loadDailySales() async {
    final now = DateTime.now();
    DateTime startDate;
    switch (_selectedPeriod) {
      case 'weekly':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case 'monthly':
        startDate = DateTime(now.year, now.month - 1, now.day);
        break;
      default:
        startDate = DateTime(now.year - 1, now.month, now.day);
    }
    
    final response = await supabase
        .from('orders')
        .select('created_at, total_price')
        .eq('restaurant_id', _restaurantId!)
        .eq('status', 'delivered')
        .gte('created_at', startDate.toIso8601String());
    
    _dailySales = {};
    for (var order in response) {
      final date = DateTime.parse(order['created_at']).toLocal();
      final key = _selectedPeriod == 'yearly' 
          ? '${date.month}/${date.year}'
          : '${date.day}/${date.month}';
      _dailySales[key] = (_dailySales[key] ?? 0) + (order['total_price'] as num).toDouble();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('الإحصائيات'), backgroundColor: Colors.deepOrange),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final totalMRU = _totalRevenue;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإحصائيات والتقارير'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStatistics),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildPeriodButton('أسبوعي', 'weekly'),
                    _buildPeriodButton('شهري', 'monthly'),
                    _buildPeriodButton('سنوي', 'yearly'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard('إجمالي الطلبات', '$_totalOrders', Icons.shopping_bag, Colors.blue),
                const SizedBox(width: 12),
                _buildStatCard('الطلبات المكتملة', '$_completedOrders', Icons.check_circle, Colors.green),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatCard('الطلبات الملغاة', '$_cancelledOrders', Icons.cancel, Colors.red),
                const SizedBox(width: 12),
                _buildStatCard('الإيرادات', CurrencyUtils.format(totalMRU), Icons.attach_money, Colors.orange),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('المبيعات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    SizedBox(height: 200, child: _buildBarChart()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('أكثر الوجبات مبيعاً', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_topItems.isEmpty)
                      const Center(child: Text('لا توجد بيانات'))
                    else
                      ..._topItems.asMap().entries.map((entry) {
                        final index = entry.key + 1;
                        final item = entry.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange.shade100,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Center(child: Text('$index', style: const TextStyle(fontWeight: FontWeight.bold))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(item['name'])),
                              Text('${item['count']} طلب', style: const TextStyle(fontWeight: FontWeight.bold)),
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

  Widget _buildPeriodButton(String label, String period) {
    final isSelected = _selectedPeriod == period;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _selectedPeriod = period;
          _loadDailySales();
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.deepOrange : Colors.grey.shade200,
        foregroundColor: isSelected ? Colors.white : Colors.black,
      ),
      child: Text(label),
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
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    if (_dailySales.isEmpty) {
      return const Center(child: Text('لا توجد بيانات للفترة المحددة'));
    }
    
    final entries = _dailySales.entries.take(7).toList();
    final spots = <FlSpot>[];
    for (int i = 0; i < entries.length; i++) {
      spots.add(FlSpot(i.toDouble(), entries[i].value));
    }
    
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: spots.isEmpty ? 100 : spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.1,
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < entries.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(entries[index].key, style: const TextStyle(fontSize: 10)),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: spots.asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.y,
                color: Colors.deepOrange,
                width: 20,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}