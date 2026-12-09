import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'core/supabase_config.dart';
import 'screens/address_screen.dart';
import 'screens/admin_consults_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_inventory_screen.dart';
import 'screens/admin_orders_screen.dart';
import 'screens/admin_reports_screen.dart';
import 'screens/ar_01_screen.dart';
import 'screens/ar_02_screen.dart';
import 'screens/ar_03_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/consult_setup_screen.dart';
import 'screens/design_system_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/help_support_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/my_orders_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/offline_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/order_tracking_screen.dart';
import 'screens/out_of_stock_screen.dart';
import 'screens/payment_failed_screen.dart';
import 'screens/pharmacist_chat_screen.dart';
import 'screens/prescription_review_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/product_showcase_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/return_complaint_screen.dart';
import 'screens/search_results_screen.dart';
import 'screens/specialists_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/upload_prescription_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      SupabaseConfig.initialized = true;
    } catch (error) {
      debugPrint('Supabase initialize error: $error');
    }
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const AlOlaPharmacyApp(),
    ),
  );
}

class AlOlaPharmacyApp extends StatelessWidget {
  const AlOlaPharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'العلا فارما',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const MainShell(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/cart': (context) => const CartScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/design-system': (context) => const DesignSystemScreen(),
        '/main': (context) => const MainShell(),
        '/addresses': (context) => const AddressScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/admin/consults': (context) => const AdminConsultsScreen(),
        '/admin/inventory': (context) => const AdminInventoryScreen(),
        '/admin/orders': (context) => const AdminOrdersScreen(),
        '/admin/reports': (context) => const AdminReportsScreen(),
        '/ar/1': (context) => const AR01Screen(),
        '/ar/2': (context) => const AR02Screen(),
        '/ar/3': (context) => const AR03Screen(),
        '/categories': (context) => const CategoriesScreen(),
        '/checkout': (context) => const CheckoutScreen(),
        '/consult-setup': (context) => const ConsultSetupScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
        '/help': (context) => const HelpSupportScreen(),
        '/orders': (context) => const MyOrdersScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/offline': (context) => const OfflineScreen(),
        '/order-detail': (context) => const OrderDetailScreen(),
        '/order-tracking': (context) => const OrderTrackingScreen(),
        '/out-of-stock': (context) => const OutOfStockScreen(),
        '/payment-failed': (context) => const PaymentFailedScreen(),
        '/chat': (context) => const PharmacistChatScreen(),
        '/prescription-review': (context) => const PrescriptionReviewScreen(),
        '/product': (context) => const ProductDetailScreen(),
        '/products': (context) => const ProductShowcaseScreen(),
        '/register-page': (context) => const RegisterScreen(),
        '/reset-password': (context) => const ResetPasswordScreen(),
        '/complaint': (context) => const ReturnComplaintScreen(),
        '/search': (context) => const SearchResultsScreen(),
        '/specialists': (context) => const SpecialistsScreen(),
        '/splash': (context) => const SplashScreen(),
        '/upload-prescription': (context) => const UploadPrescriptionScreen(),
      },
    );
  }
}
