import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/cart_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/menu_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/screens/login_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/dashboard_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/new_order_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/payment_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/order_history_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/sales_report_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/menu_management_screen.dart';
import 'package:nasi_kerabu_kachi_pos/screens/team_screen.dart';
import 'package:nasi_kerabu_kachi_pos/services/seed_data.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to landscape orientation for iPad POS usage
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Hide system UI overlays for full-screen kiosk-like experience
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Seed initial data if Firestore collections are empty
    final seedService = SeedDataService();
    await seedService.checkAndSeedData();
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
    debugPrint('App will run with limited functionality.');
  }

  runApp(const NasiKerabuKachiApp());
}

class NasiKerabuKachiApp extends StatelessWidget {
  const NasiKerabuKachiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => MenuProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title: 'Nasi Kerabu Kachi POS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/new-order': (context) => const NewOrderScreen(),
          '/payment': (context) => const PaymentScreen(),
          '/order-history': (context) => const OrderHistoryScreen(),
          '/sales-report': (context) => const SalesReportScreen(),
          '/menu-management': (context) => const MenuManagementScreen(),
          '/team': (context) => const TeamScreen(),
        },
      ),
    );
  }
}
