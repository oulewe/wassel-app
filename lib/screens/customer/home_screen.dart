import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:wassel_app/providers/cart_provider.dart';
import 'package:wassel_app/providers/auth_provider.dart';
import 'package:wassel_app/screens/customer/menu_page.dart';
import 'package:wassel_app/screens/cart_screen.dart';
import 'package:wassel_app/screens/customer/orders_screen.dart';
import 'package:wassel_app/services/ai_recommendation_service.dart';
import 'package:wassel_app/screens/customer/offers_screen.dart';
import 'package:wassel_app/models/offer_model.dart';
import 'package:wassel_app/utils/currency_utils.dart';
import 'package:wassel_app/widgets/voice_search_button.dart'; // ✅ أضف هذا
import 'package:wassel_app/screens/camera_search_screen.dart'; // ✅ أضف هذا
import 'package:wassel_app/screens/customer/nearby_restaurants_screen.dart'; // ✅ أضف هذا

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final supabase = Supabase.instance.client;
  final aiService = AIRecommendationService();
  List restaurants = [];
  List<OfferModel> _offers = [];
  List<Map<String, dynamic>> _recommendations = [];
  bool isLoading = true;
  bool _isLoadingOffers = true;
  bool _isLoadingRecommendations = true;

  @override
  void initState() {
    super.initState();
    fetchRestaurants();
    _loadOffers();
    _loadRecommendations();
  }

  Future<void> fetchRestaurants() async {
    setState(() => isLoading = true);
    try {
      final data = await supabase.from('restaurants').select();
      setState(() {
        restaurants = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadOffers() async {
    setState(() => _isLoadingOffers = true);
    try {
      final response = await supabase
          .from('offers')
          .select()
          .eq('is_active', true);
      setState(() {
        _offers = response.map((json) => OfferModel.fromJson(json)).toList();
        _isLoadingOffers = false;
      });
    } catch (e) {
      setState(() => _isLoadingOffers = false);
    }
  }

  Future<void> _loadRecommendations() async {
    setState(() => _isLoadingRecommendations = true);
    try {
      final user = supabase.auth.currentUser;
      if (user != null) {
        final recommendations = await aiService.getRecommendations(user.id);
        setState(() {
          _recommendations = recommendations;
          _isLoadingRecommendations = false;
        });
      } else {
        setState(() => _isLoadingRecommendations = false);
      }
    } catch (e) {
      setState(() => _isLoadingRecommendations = false);
    }
  }

  Future<void> _logout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wassel'),
        centerTitle: true,
        actions: [
          // ✅ زر البحث الصوتي
          VoiceSearchButton(
            onSearchResult: (query) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CameraSearchScreen(),
                ),
              );
            },
          ),
          // ✅ زر تصوير وجبة
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CameraSearchScreen(),
                ),
              );
            },
            tooltip: 'تصوير وجبة',
          ),
          // ✅ زر المطاعم القريبة
          IconButton(
            icon: const Icon(Icons.location_on),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NearbyRestaurantsScreen(),
                ),
              );
            },
            tooltip: 'مطاعم قريبة',
          ),
          // ✅ زر العروض
          IconButton(
            icon: const Icon(Icons.local_offer),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OffersScreen()),
              );
            },
            tooltip: 'العروض',
          ),
          Consumer<CartProvider>(
            builder: (context, cart, child) => Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: Text('${cart.itemCount}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen())),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            onSelected: (value) {
              if (value == 'logout') _logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'orders', child: Text('طلباتي')),
              PopupMenuItem(value: 'logout', child: Text('تسجيل الخروج')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            fetchRestaurants(),
            _loadOffers(),
            _loadRecommendations(),
          ]);
        },
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  children: [
                    if (_offers.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildOffersSection(),
                    ],
                    if (_recommendations.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildRecommendationsSection(),
                    ],
                    const SizedBox(height: 8),
                    _buildRestaurantsSection(),
                  ],
                ),
              ),
      ),
    );
  }

  // ✅ دالة عرض العروض
  Widget _buildOffersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🎉 عروض اليوم',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'عرض الكل',
                style: TextStyle(color: Colors.deepOrange),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _offers.length,
            itemBuilder: (context, index) {
              final offer = _offers[index];
              return _buildOfferCard(offer);
            },
          ),
        ),
      ],
    );
  }

  // ✅ دالة عرض بطاقة العرض
  Widget _buildOfferCard(OfferModel offer) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            if (offer.imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  offer.imageUrl!,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: const Icon(Icons.local_offer, size: 50),
                  ),
                ),
              ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        offer.getFormattedDiscount(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offer.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      offer.description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ دالة عرض اقتراحات AI
  Widget _buildRecommendationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.recommend, color: Colors.deepOrange),
              SizedBox(width: 8),
              Text(
                'اقتراحات لك',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _recommendations.length,
            itemBuilder: (context, index) {
              final item = _recommendations[index];
              return _buildRecommendationCard(item);
            },
          ),
        ),
      ],
    );
  }

  // ✅ دالة عرض بطاقة الاقتراح
  Widget _buildRecommendationCard(Map<String, dynamic> item) {
    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fastfood,
              size: 50,
              color: Colors.deepOrange,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                item['name'] ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              CurrencyUtils.format(
                (item['price'] as num?)?.toDouble() ?? 0,
              ),
              style: const TextStyle(
                color: Colors.deepOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ دالة عرض قائمة المطاعم
  Widget _buildRestaurantsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '📍 مطاعم قريبة منك',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        restaurants.isEmpty
            ? const Center(child: Text('لا توجد مطاعم'))
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: restaurants.length,
                itemBuilder: (context, index) {
                  final item = restaurants[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: item['image_url'] ?? '',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            width: 50,
                            height: 50,
                            color: Colors.grey[200],
                            child: const Icon(Icons.restaurant),
                          ),
                        ),
                      ),
                      title: Text(
                        item['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(item['category'] ?? 'مطعم'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        print('🖱️ تم الضغط على مطعم: ${item['name']}');
                        print('🆔 ID المطعم: ${item['id']}');
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MenuPage(
                              restaurantId: item['id'], 
                              restaurantName: item['name']
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
      ],
    );
  }
}