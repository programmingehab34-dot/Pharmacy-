import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'chat_inbox_screen.dart';
import 'med_reminders_screen.dart';
import 'notifications_screen.dart';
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
    final featured = (state.products.toList()
          ..sort((a, b) {
            if (a.inStock != b.inStock) return a.inStock ? -1 : 1;
            final bySold = b.sold.compareTo(a.sold);
            return bySold != 0 ? bySold : b.rating.compareTo(a.rating);
          }))
        .take(8)
        .toList();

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
              const SizedBox(height: 18),
              _HeroBanner(
                onTap: () => _push(context, const ProductShowcaseScreen()),
              ),
              const SizedBox(height: 12),
              Card(
                color: AppColors.ice,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.local_pharmacy_rounded,
                        color: AppColors.primary),
                  ),
                  title: const Text('تسوّق من عدة صيدليات'),
                  subtitle: const Text('اعرض الأسعار وقارن العروض قبل الطلب'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => Navigator.of(context).pushNamed('/pharmacies'),
                ),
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
                      onTap: () =>
                          _push(context, const UploadPrescriptionScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.support_agent_rounded,
                      label: 'استشر الصيدلاني',
                      color: AppColors.primary,
                      background: AppColors.ice,
                      onTap: () => _push(
                        context,
                        const ChatInboxScreen(asPharmacist: false),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.alarm_rounded,
                      label: 'تذكير الأدوية',
                      color: AppColors.successText,
                      background: AppColors.successSoft,
                      onTap: () => _push(context, const MedRemindersScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'حسب القسم',
                actionText: 'عرض الكل',
                onAction: () => _push(context, const CategoriesScreen()),
              ),
              SizedBox(
                height: 116,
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
                onAction: () => _push(context, const ProductShowcaseScreen()),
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
                        onViewCart: () => _push(context, const CartScreen()),
                      ),
                    );
                  },
                ),
              ),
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
                      onPressed: () => _push(
                        context,
                        const ChatInboxScreen(asPharmacist: false),
                      ),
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
    return Row(
      children: [
        const AppLogo(size: 46, showText: false),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            userName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        SoftButton(
          icon: Icons.notifications_none_rounded,
          badge: state.unreadNotifications,
          onPressed: () =>
              HomeScreen._push(context, const NotificationsScreen()),
        ),
        const SizedBox(width: 8),
        SoftButton(
          icon: Icons.shopping_cart_rounded,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 20, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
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
                        style: TextStyle(
                            color: Colors.white70, fontSize: 12.5),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 38,
                        child: FilledButton(
                          onPressed: onTap,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryDark,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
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
                const SizedBox(width: 12),
                Container(
                  width: 92,
                  height: 92,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/medication_hero.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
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
