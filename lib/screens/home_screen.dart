import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'consult_setup_screen.dart';
import 'med_reminders_screen.dart';
import 'notifications_screen.dart';
import 'order_tracking_screen.dart';
import 'product_detail_screen.dart';
import 'product_showcase_screen.dart';
import 'search_results_screen.dart';
import 'upload_prescription_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final featured = state.products.take(8).toList();
    final currentOrder =
        state.currentOrders.isEmpty ? null : state.currentOrders.first;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: state.refreshAll,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              _Header(state: state, userName: user?.name ?? 'زائر'),
              const SizedBox(height: 16),
              AppSearchField(
                readOnly: true,
                onTap: () => _push(context, const SearchResultsScreen()),
              ),
              if (state.lastError != null) ...[
                const SizedBox(height: 10),
                StatusBanner(
                  message: 'تعذر تحديث بعض البيانات، تحقق من اتصالك.',
                  actionLabel: 'تحديث',
                  onAction: () => state.refreshAll(),
                ),
              ],
              if (currentOrder != null) ...[
                const SizedBox(height: 16),
                AppCard(
                  onTap: () => _push(context, const OrderTrackingScreen()),
                  color: AppColors.ice.withOpacity(0.38),
                  border: BorderSide(
                      color: AppColors.primary.withOpacity(0.22)),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: AppGradients.nightSoft,
                              borderRadius: BorderRadius.circular(13),
                              boxShadow: AppShadows.primary,
                            ),
                            child: const Icon(
                                Icons.local_shipping_rounded,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text('طلبك الحالي',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryDark)),
                                    const SizedBox(width: 6),
                                    Text('#${currentOrder.id}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.gray)),
                                    if (state.liveConnected) ...[
                                      const SizedBox(width: 7),
                                      const PulseDot(
                                          color: AppColors.success,
                                          size: 6),
                                      const Text('مباشر',
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.successText)),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                    '${currentOrder.itemCount} منتجات • ${formatMoney(currentOrder.total)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.gray)),
                              ],
                            ),
                          ),
                          StatusChip(
                              status: currentOrder.status, compact: true),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _MiniTracker(status: currentOrder.status),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _HeroBanner(
                onTap: () =>
                    _push(context, const ProductShowcaseScreen()),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.upload_file_rounded,
                      label: 'ارفع روشتتك',
                      color: AppColors.coralText,
                      background: AppColors.coralSoft,
                      onTap: () => _push(
                          context, const UploadPrescriptionScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.support_agent_rounded,
                      label: 'استشر الصيدلاني',
                      color: AppColors.primary,
                      background: AppColors.ice,
                      onTap: () =>
                          _push(context, const ConsultSetupScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.alarm_rounded,
                      label: 'تذكير الأدوية',
                      color: AppColors.successText,
                      background: AppColors.successSoft,
                      onTap: () =>
                          _push(context, const MedRemindersScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.local_shipping_rounded,
                      label: 'تتبع طلبك',
                      color: AppColors.warningText,
                      background: AppColors.warningSoft,
                      onTap: () =>
                          _push(context, const OrderTrackingScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'تسوق حسب القسم',
                actionText: 'عرض الكل',
                onAction: () => _push(context, const CategoriesScreen()),
              ),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppCategories.list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = AppCategories.list[index];
                    return SizedBox(
                      width: 92,
                      child: CategoryTile(
                        category: category,
                        onTap: () => _push(
                          context,
                          ProductShowcaseScreen(category: category),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'منتجات مختارة',
                actionText: 'كل المنتجات',
                onAction: () =>
                    _push(context, const ProductShowcaseScreen()),
              ),
              SizedBox(
                height: 252,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: featured.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final product = featured[index];
                    return SizedBox(
                      width: 164,
                      child: ProductCard(
                        product: product,
                        onTap: () => _push(
                          context,
                          ProductDetailScreen(product: product),
                        ),
                        onAdd: () => _addToCart(context, product),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              const _OfferBanner(),
              const SizedBox(height: 24),
              AppCard(
                color: AppColors.primaryDark,
                border: const BorderSide(color: AppColors.primaryDark),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.medical_services_rounded,
                          color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('صيدلاني متاح الآن',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                          SizedBox(height: 3),
                          Text('استشارة مجانية وسريعة عبر المحادثة',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () =>
                          _push(context, const ConsultSetupScreen()),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primaryDark,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      child: const Text('محادثة'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.verified_user_rounded,
                      size: 15, color: AppColors.grayLight),
                  SizedBox(width: 6),
                  Text('منتجات أصلية 100% • توصيل سريع • دفع آمن',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.grayLight)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _addToCart(BuildContext context, Product product) async {
    final state = context.read<AppState>();
    final ok = await state.addToCart(product);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              state.lastError ?? 'تعذر إضافة المنتج إلى السلة، حاول مرة أخرى'),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت إضافة ${product.name} إلى السلة'),
        action: SnackBarAction(
          label: 'عرض السلة',
          textColor: AppColors.ice,
          onPressed: () => _push(context, const CartScreen()),
        ),
      ),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

class _Header extends StatelessWidget {
  final AppState state;
  final String userName;

  const _Header({required this.state, required this.userName});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'صباح الخير'
        : hour < 17
            ? 'مساء الخير'
            : 'مساء النور';
    return Row(
      children: [
        const AppLogo(size: 42, showText: false),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$greeting 👋',
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.gray)),
              Text(userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
            ],
          ),
        ),
        SoftButton(
          icon: Icons.notifications_none_rounded,
          badge: state.unreadNotifications,
          onPressed: () => HomeScreen._push(
              context, const NotificationsScreen()),
        ),
        const SizedBox(width: 8),
        SoftButton(
          icon: Icons.shopping_bag_outlined,
          badge: state.cartCount,
          onPressed: () => HomeScreen._push(context, const CartScreen()),
        ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _HeroBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 172,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF08263B),
            AppColors.primaryDark,
            AppColors.primary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withOpacity(0.32),
            blurRadius: 28,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.gold.withOpacity(0.30),
                  width: 1.5,
                ),
              ),
            ),
          ),
          Positioned(
            top: -38,
            right: -18,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.10),
                  width: 1,
                ),
              ),
            ),
          ),
          Positioned(
            top: -40,
            left: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 18,
            top: 24,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.goldLight.withOpacity(0.30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.14),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.local_pharmacy_rounded,
                  color: Colors.white, size: 38),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 96, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.coralText,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('توصيل إلى بابك',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'عنايتك اليومية\nفي مكان واحد',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.25,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'اطلب أدويتك ومنتجات العناية، والدفع عند الاستلام',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const Spacer(),
                SizedBox(
                  height: 38,
                  child: FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 38),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('تسوق الآن'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferBanner extends StatelessWidget {
  const _OfferBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.coralSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD5CA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.local_shipping_rounded,
                color: Colors.white, size: 23),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('توصيل مجاني',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8C2C17))),
                SizedBox(height: 2),
                Text('للطلبات التي تتجاوز 10,000 ر.ي داخل المدينة',
                    style: TextStyle(
                        fontSize: 12, color: Color(0xFF9C4B36))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTracker extends StatelessWidget {
  final String status;

  const _MiniTracker({required this.status});

  int get _activeIndex {
    switch (status) {
      case 'confirmed':
      case 'preparing':
        return 1;
      case 'shipped':
        return 2;
      case 'delivered':
        return 3;
      default:
        return 0;
    }
  }

  bool get _delivered => status == 'delivered';

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.receipt_long_rounded,
      Icons.inventory_2_rounded,
      Icons.local_shipping_rounded,
      Icons.check_circle_rounded,
    ];
    const labels = ['الطلب', 'التجهيز', 'التوصيل', 'التسليم'];
    final active = _activeIndex;

    return Row(
      children: [
        for (var i = 0; i < icons.length; i++) ...[
          _step(
            icons[i],
            labels[i],
            done: i < active || _delivered,
            current: i == active && !_delivered,
          ),
          if (i < icons.length - 1) _line(done: i < active),
        ],
      ],
    );
  }

  Widget _step(IconData icon, String label,
      {required bool done, required bool current}) {
    final filled = done || current;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          width: current ? 31 : 28,
          height: current ? 31 : 28,
          decoration: BoxDecoration(
            gradient: done ? AppGradients.nightSoft : null,
            color: done
                ? null
                : current
                    ? Colors.white
                    : AppColors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: filled ? AppColors.primary : AppColors.line,
              width: current ? 2 : 1.2,
            ),
            boxShadow: current
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            done ? Icons.check_rounded : icon,
            size: current ? 15 : 13.5,
            color: done
                ? Colors.white
                : filled
                    ? AppColors.primary
                    : AppColors.grayLight,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: filled ? FontWeight.w700 : FontWeight.w500,
            color: current
                ? AppColors.primaryDark
                : done
                    ? AppColors.ink
                    : AppColors.grayLight,
          ),
        ),
      ],
    );
  }

  Widget _line({required bool done}) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 360),
        height: 2.5,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: done ? AppColors.primary : AppColors.line,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}
