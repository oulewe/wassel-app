import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wassel_app/providers/auth_provider.dart';
import 'package:wassel_app/providers/cart_provider.dart';
import 'package:wassel_app/providers/order_provider.dart';
import 'package:wassel_app/providers/restaurant_order_provider.dart';
import 'package:wassel_app/providers/admin_provider.dart';
import 'package:wassel_app/providers/menu_provider.dart';
import 'package:wassel_app/providers/group_order_provider.dart';
import 'package:wassel_app/providers/coupon_provider.dart';
import 'package:wassel_app/providers/takeaway_provider.dart';  // ✅ أضف هذا
import 'package:wassel_app/screens/auth/login_screen.dart';
import 'package:wassel_app/screens/customer/home_screen.dart';
import 'package:wassel_app/screens/customer/create_group_order_screen.dart';
import 'package:wassel_app/screens/customer/join_group_order_screen.dart';
import 'package:wassel_app/screens/customer/group_order_session_screen.dart';
import 'package:wassel_app/screens/restaurant/orders_list_screen.dart';
import 'package:wassel_app/screens/restaurant/menu_management_screen.dart';
import 'package:wassel_app/screens/restaurant/restaurant_profile_screen.dart';
import 'package:wassel_app/screens/admin/dashboard_screen.dart';
import 'package:wassel_app/screens/shared/track_shared_order_screen.dart';
import 'package:wassel_app/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Supabase
  await Supabase.initialize(
    url: 'https://mkyotqhdwplhvmmmjruv.supabase.co',
    anonKey: 'sb_publishable_RgrswWbi1LakDcSF4OqUfg_-0jdg1Ho',
  );

  // تهيئة إشعارات الدفع
  await NotificationService().init();

  // تهيئة الترجمة
  await EasyLocalization.ensureInitialized();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('ar'),
      startLocale: const Locale('ar'),
      useOnlyLangCode: true,
      assetLoader: const RootBundleAssetLoader(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => CartProvider()),
        ChangeNotifierProvider(create: (context) => OrderProvider()),
        ChangeNotifierProvider(create: (context) => RestaurantOrderProvider()),
        ChangeNotifierProvider(create: (context) => AdminProvider()),
        ChangeNotifierProvider(create: (context) => MenuProvider()),
        ChangeNotifierProvider(create: (context) => GroupOrderProvider()),
        ChangeNotifierProvider(create: (context) => CouponProvider()),
        ChangeNotifierProvider(create: (context) => TakeawayProvider()),  // ✅ أضف هذا
      ],
      child: MaterialApp(
        title: 'Wassel',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
          fontFamily: GoogleFonts.cairo().fontFamily,
        ),
        initialRoute: '/login',
        // ✅ إضافة شعار التطبيق في AppBar لجميع الصفحات
        builder: (context, child) {
          return Scaffold(
            appBar: AppBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 40,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.restaurant, size: 30);
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Wassel',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              centerTitle: true,
              elevation: 0,
            ),
            body: child,
          );
        },
        routes: {
          '/login': (context) => const LoginScreen(),
          '/customer': (context) => const CustomerHomeScreen(),
          '/restaurant': (context) => ChangeNotifierProvider(
            create: (_) => RestaurantOrderProvider(),
            child: const RestaurantOrdersScreen(),
          ),
          '/admin': (context) => const AdminDashboardScreen(),
          '/menu-management': (context) => const MenuManagementScreen(),
          '/join-group-order': (context) => const JoinGroupOrderScreen(),
        },
        onGenerateRoute: (settings) {
          // معالجة route لشاشة المطعم (تأكد من وجود Provider)
          if (settings.name == '/restaurant') {
            return MaterialPageRoute(
              builder: (context) => ChangeNotifierProvider(
                create: (_) => RestaurantOrderProvider(),
                child: const RestaurantOrdersScreen(),
              ),
            );
          }
          
          // معالجة route لإنشاء طلب جماعي
          if (settings.name == '/create-group-order') {
            final args = settings.arguments as Map<String, String>?;
            return MaterialPageRoute(
              builder: (context) => CreateGroupOrderScreen(
                restaurantId: args?['restaurantId'] ?? '',
                restaurantName: args?['restaurantName'] ?? '',
              ),
            );
          }
          
          // معالجة route لجلسة الطلب الجماعي
          if (settings.name == '/group-order-session') {
            final args = settings.arguments as String?;
            return MaterialPageRoute(
              builder: (context) => GroupOrderSessionScreen(
                sessionCode: args ?? '',
              ),
            );
          }
          
          // معالجة route لملف تعريف المطعم
          if (settings.name == '/restaurant-profile') {
            final args = settings.arguments as Map<String, String>?;
            return MaterialPageRoute(
              builder: (context) => RestaurantProfileScreen(
                restaurantId: args?['restaurantId'] ?? '',
                restaurantName: args?['restaurantName'] ?? '',
              ),
            );
          }
          
          // معالجة route لتتبع الطلب المشترك
          if (settings.name?.startsWith('/track-shared-order') == true) {
            final uri = Uri.parse(settings.name!);
            final code = uri.queryParameters['code'];
            return MaterialPageRoute(
              builder: (context) => TrackSharedOrderScreen(shareCode: code ?? ''),
            );
          }
          
          // إذا لم يتم العثور على route، انتقل إلى شاشة تسجيل الدخول
          return MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          );
        },
      ),
    );
  }
}