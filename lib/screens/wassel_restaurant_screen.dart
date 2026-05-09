import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/admin_provider.dart';

class WasselRestaurantScreen extends StatefulWidget {
  @override
  State<WasselRestaurantScreen> createState() => _WasselRestaurantScreenState();
}

class _WasselRestaurantScreenState extends State<WasselRestaurantScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminProvider>(context, listen: false);
      provider.fetchRestaurants();
      
      // 🔴 أضف هذا للتأكد من أن البيانات تجلب
      Future.delayed(Duration(seconds: 2), () {
        print('عدد المطاعم: \${provider.restaurants.length}');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final adminProvider = Provider.of<AdminProvider>(context);
    final restaurants = adminProvider.restaurants;

    // 🔴 أضف هذا لترى عدد المطاعم على الشاشة
    return Scaffold(
      appBar: AppBar(
        title: Text('لوحة Wassel Restaurant - المطاعم'),
        backgroundColor: Colors.deepPurple,
      ),
      drawer: _buildDrawer(context),
      body: Column(
        children: [
          // 🔴 مؤقت لمعرفة عدد المطاعم
          Container(
            color: Colors.yellow,
            padding: EdgeInsets.all(8),
            child: Text(
              'عدد المطاعم: \${restaurants.length}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: restaurants.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('جاري تحميل المطاعم...'),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: restaurants.length,
                    itemBuilder: (context, index) {
                      final restaurant = restaurants[index];
                      return Card(
                        margin: EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade100,
                            child: Icon(Icons.restaurant, color: Colors.deepPurple),
                          ),
                          title: Text(
                            restaurant.name,
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(restaurant.location ?? 'لا يوجد عنوان'),
                          trailing: Chip(
                            label: Text('0 طلب'),
                            backgroundColor: Colors.orange.shade100,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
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
              Navigator.pushReplacementNamed(context, '/projects');
            },
          ),
          ListTile(
            leading: Icon(Icons.restaurant),
            title: Text('لوحة Wassel Restaurant'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
