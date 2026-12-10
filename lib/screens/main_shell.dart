import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'categories_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'my_orders_screen.dart';
import 'profile_screen.dart';
import 'specialists_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.loading) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: AppGradients.ice,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.iceDeep),
                      boxShadow: AppShadows.card,
                    ),
                    child: const AppLogo(size: 64, showText: false),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'جارٍ تجهيز صيدليتك...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'نحدّث المنتجات وحالة طلباتك',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const ShimmerBox(width: 220, height: 16),
                  const SizedBox(height: 9),
                  const ShimmerBox(width: 150, height: 12),
                  const SizedBox(height: 26),
                  Row(
                    children: const [
                      Expanded(
                        child: ShimmerBox(height: 84, radius: BorderRadius.all(Radius.circular(16))),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: ShimmerBox(height: 84, radius: BorderRadius.all(Radius.circular(16))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (state.initError != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('تعذر الاتصال'),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: ErrorStateView(
            title: 'تعذر الاتصال بالصيدلية',
            message: state.initError!,
            retryLabel: 'إعادة المحاولة',
            onRetry: () {
              state.retry();
            },
          ),
        ),
      );
    }

    if (!state.isLoggedIn) {
      return const LoginScreen();
    }

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          CategoriesScreen(),
          SpecialistsScreen(),
          MyOrdersScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onChanged: (value) => setState(() => _index = value),
      ),
    );
  }
}
