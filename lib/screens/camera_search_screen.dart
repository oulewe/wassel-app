import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CameraSearchScreen extends StatefulWidget {
  const CameraSearchScreen({super.key});

  @override
  State<CameraSearchScreen> createState() => _CameraSearchScreenState();
}

class _CameraSearchScreenState extends State<CameraSearchScreen> {
  final supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();
  XFile? _image;
  bool _isProcessing = false;
  List<Map<String, dynamic>> _similarItems = [];
  String? _detectedLabel;
  final TextEditingController _searchController = TextEditingController();

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      setState(() {
        _image = image;
        _isProcessing = true;
      });
      await _searchSimilarFoodsByImage(image);
    }
  }

  Future<void> _searchSimilarFoodsByImage(XFile image) async {
    // محاكاة التعرف على الوجبة من الصورة
    // في التطبيق الحقيقي، يمكن استخدام Google ML Kit أو API خارجي
    await Future.delayed(const Duration(seconds: 2));
    
    setState(() {
      _detectedLabel = 'وجبة تم اكتشافها';
      _isProcessing = false;
    });
    
    await _searchSimilarFoods(_detectedLabel!);
  }

  Future<void> _searchSimilarFoods(String query) async {
    final response = await supabase
        .from('menu_items')
        .select('*, restaurants(name)')
        .ilike('name', '%$query%')
        .limit(20);
    
    setState(() {
      _similarItems = List<Map<String, dynamic>>.from(response);
    });
  }

  void _addToCart(Map<String, dynamic> item) {
    // إضافة إلى السلة
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم إضافة ${item['name']} إلى السلة'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تصوير وجبة'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: FoodSearchDelegate(),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // شريط البحث
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ابحث عن وجبة...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.camera_alt),
                  onPressed: _pickImage,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  _searchSimilarFoods(value);
                }
              },
            ),
          ),
          
          // النتائج
          Expanded(
            child: _similarItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.restaurant_menu, size: 80, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('ابحث عن وجبة'),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _pickImage,
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('تصوير وجبة'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _similarItems.length,
                    itemBuilder: (context, index) {
                      final item = _similarItems[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepOrange,
                            child: Text('${index + 1}'),
                          ),
                          title: Text(
                            item['name'],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(item['restaurants']['name']),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${(item['price'] as num).toDouble().toStringAsFixed(2)} MRU',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                ),
                              ),
                              const SizedBox(height: 4),
                              IconButton(
                                icon: const Icon(Icons.add_shopping_cart, size: 20),
                                onPressed: () => _addToCart(item),
                                tooltip: 'أضف إلى السلة',
                              ),
                            ],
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
}

// دالة البحث
class FoodSearchDelegate extends SearchDelegate<String> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _searchResults = [];

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
          _searchResults = [];
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('ابحث عن وجبة أو مطعم'),
          ],
        ),
      );
    }
    
    return FutureBuilder(
      future: _search(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return _buildResults();
      },
    );
  }

  Future<void> _search() async {
    final response = await supabase
        .from('menu_items')
        .select('*, restaurants(name)')
        .ilike('name', '%$query%')
        .limit(20);
    
    _searchResults = List<Map<String, dynamic>>.from(response);
  }

  Widget _buildResults() {
    if (_searchResults.isEmpty) {
      return const Center(child: Text('لا توجد نتائج'));
    }
    
    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final item = _searchResults[index];
        return ListTile(
          leading: const Icon(Icons.fastfood, color: Colors.deepOrange),
          title: Text(item['name']),
          subtitle: Text(item['restaurants']['name']),
          trailing: Text('${(item['price'] as num).toDouble().toStringAsFixed(2)} MRU'),
          onTap: () {
            close(context, item['name']);
            // يمكن إضافة إلى السلة أو الانتقال للتفاصيل
          },
        );
      },
    );
  }
}