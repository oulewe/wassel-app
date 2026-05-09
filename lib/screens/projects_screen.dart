import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/admin_provider.dart';

class ProjectsScreen extends StatefulWidget {
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminProvider>(context, listen: false);
      provider.fetchRestaurants();
      provider.fetchUsers();
      provider.fetchOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final adminProvider = Provider.of<AdminProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('لوحة Projects - نظرة عامة'),
        backgroundColor: Colors.deepPurple,
      ),
      drawer: _buildDrawer(context),
      body: RefreshIndicator(
        onRefresh: () async {
          await adminProvider.fetchRestaurants();
          await adminProvider.fetchUsers();
          await adminProvider.fetchOrders();
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إحصائيات المشروع',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'المطاعم',
                      '\${adminProvider.totalRestaurants}',
                      Icons.restaurant,
                      Colors.blue,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'المستخدمين',
                      '\${adminProvider.totalUsers}',
                      Icons.people,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'الطلبات',
                      '\${adminProvider.totalOrders}',
                      Icons.shopping_bag,
                      Colors.orange,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'الإيرادات',
                      '\MRU\${adminProvider.totalRevenue.toStringAsFixed(2)}',
                      Icons.attach_money,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              Text(
                'قائمة المطاعم',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: adminProvider.restaurants.length > 3 ? 3 : adminProvider.restaurants.length,
                itemBuilder: (context, index) {
                  final restaurant = adminProvider.restaurants[index];
                  return ListTile(
                    leading: Icon(Icons.restaurant, color: Colors.deepPurple),
                    title: Text(restaurant.name),
                    subtitle: Text(restaurant.location ?? 'لا يوجد عنوان'), // تغيير address إلى location
                    trailing: Icon(Icons.arrow_forward_ios, size: 16),
                  );
                },
              ),
              if (adminProvider.restaurants.length > 3)
                TextButton(
                  onPressed: () {
                    // عرض كل المطاعم
                  },
                  child: Text('عرض الكل'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 4),
            Text(title, style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Colors.deepPurple),
            child: Text(
              'القائمة الرئيسية',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          ListTile(
            leading: Icon(Icons.dashboard),
            title: Text('لوحة Admin'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/admin');
            },
          ),
          ListTile(
            leading: Icon(Icons.folder),
            title: Text('لوحة Projects'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.restaurant),
            title: Text('لوحة Wassel Restaurant'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/wassel-restaurant');
            },
          ),
        ],
      ),
    );
  }
}
