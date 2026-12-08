import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'screens/address_screen.dart';
import 'screens/add_card_screen.dart';
import 'screens/admin_consults_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_inventory_screen.dart';
import 'screens/admin_orders_screen.dart';
import 'screens/admin_reports_screen.dart';
import 'screens/admin_shifts_screen.dart';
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
import 'screens/med_reminders_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/offline_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/order_tracking_screen.dart';
import 'screens/otp_verification_screen.dart';
import 'screens/out_of_stock_screen.dart';
import 'screens/payment_failed_screen.dart';
import 'screens/pharmacist_chat_screen.dart';
import 'screens/pharmacist_call_screen.dart';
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
        '/add-card': (context) => const AddCardScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/admin/consults': (context) => const AdminConsultsScreen(),
        '/admin/inventory': (context) => const AdminInventoryScreen(),
        '/admin/orders': (context) => const AdminOrdersScreen(),
        '/admin/reports': (context) => const AdminReportsScreen(),
        '/admin/shifts': (context) => const AdminShiftsScreen(),
        '/ar/1': (context) => const AR01Screen(),
        '/ar/2': (context) => const AR02Screen(),
        '/ar/3': (context) => const AR03Screen(),
        '/categories': (context) => const CategoriesScreen(),
        '/checkout': (context) => const CheckoutScreen(),
        '/consult-setup': (context) => const ConsultSetupScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
        '/help': (context) => const HelpSupportScreen(),
        '/menu': (context) => const MenuScreen(),
        '/orders': (context) => const MyOrdersScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/offline': (context) => const OfflineScreen(),
        '/order-detail': (context) => const OrderDetailScreen(),
        '/order-tracking': (context) => const OrderTrackingScreen(),
        '/otp': (context) => const OtpVerificationScreen(),
        '/out-of-stock': (context) => const OutOfStockScreen(),
        '/payment-failed': (context) => const PaymentFailedScreen(),
        '/chat': (context) => const PharmacistChatScreen(),
        '/call': (context) => const PharmacistCallScreen(),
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
