import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'app_feedback.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final BorderRadius? radius;
  final BorderSide? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.radius,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = radius ?? BorderRadius.circular(20);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: borderRadius,
        border: Border.all(color: border?.color ?? AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(0.035),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: content,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
    this.padding = const EdgeInsets.only(bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          if (actionText != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionText!,
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_back_ios_new_rounded, size: 12),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AppSearchField extends StatelessWidget {
  final String hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextEditingController? controller;
  final Widget? suffixIcon;

  const AppSearchField({
    super.key,
    this.hint = 'ابحث عن دواء أو منتج...',
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.controller,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search_rounded, size: 22),
        suffixIcon: suffixIcon,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expanded;

  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2.2, color: Colors.white),
          )
        else if (icon != null) ...[
          Icon(icon, size: 19),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: child,
    );
  }
}

class SoftButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final int badge;
  final Color? color;
  final Color? background;

  const SoftButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.badge = 0,
    this.color,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: background ?? Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: color ?? AppColors.ink),
        ),
      ),
    );
    if (badge <= 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: -4,
          left: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            constraints: const BoxConstraints(minWidth: 18),
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Text(
              badge > 99 ? '99+' : '$badge',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.ice,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13.5, height: 1.6, color: AppColors.gray)),
            if (actionText != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: 200,
                child: PrimaryButton(label: actionText!, onPressed: onAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  final int value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final bool small;
  final bool mini;

  const QuantityStepper({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.small = false,
    this.mini = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = mini ? 28.0 : (small ? 36.0 : 40.0);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(mini ? 9 : 11),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(Icons.remove_rounded, onMinus, size),
          SizedBox(
            width: mini ? 22 : (small ? 26 : 34),
            child: Text('$value',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: mini ? 12 : (small ? 13 : 14.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
          ),
          _button(Icons.add_rounded, onPlus, size),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback onTap, double size) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          icon,
          size: mini ? 14 : (small ? 16 : 18),
          color: AppColors.primary,
        ),
      ),
    );
  }
}

/// زر إضافة/تحكم كمية مرتبط مباشرة بسلة التطبيق المركزية.
///
/// يقرأ الكمية من [AppState] فقط، لذلك تبقى بطاقات المنتجات وصفحة التفاصيل
/// والسلة متزامنة دائماً. عند وصول الكمية إلى صفر يُحذف العنصر من السلة.
class ProductCartControl extends StatefulWidget {
  final Product product;
  final bool mini;
  final bool showAddButton;
  final VoidCallback? onViewCart;

  const ProductCartControl({
    super.key,
    required this.product,
    this.mini = false,
    this.showAddButton = true,
    this.onViewCart,
  });

  @override
  State<ProductCartControl> createState() => _ProductCartControlState();
}

class _ProductCartControlState extends State<ProductCartControl> {
  bool _busy = false;

  Future<void> _add() async {
    if (_busy) return;
    final state = context.read<AppState>();
    setState(() => _busy = true);
    final ok = await state.addToCart(widget.product);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      AppFeedback.success(
        context,
        'تمت إضافة ${widget.product.name} إلى السلة',
        actionLabel: widget.onViewCart == null ? null : 'عرض السلة',
        onAction: widget.onViewCart,
      );
    } else {
      AppFeedback.error(
        context,
        state.lastError ?? 'تعذر إضافة المنتج إلى السلة، حاول مرة أخرى',
      );
    }
  }

  Future<void> _change(int delta) async {
    if (_busy) return;
    final state = context.read<AppState>();
    final item = state.cartItemFor(widget.product);
    if (item == null) {
      if (delta > 0) await _add();
      return;
    }

    final next = item.quantity + delta;
    if (delta > 0 && widget.product.stock <= 0) {
      AppFeedback.warning(
        context,
        '${widget.product.name} غير متوفر حالياً',
      );
      return;
    }
    if (delta > 0 && item.quantity >= widget.product.stock) {
      AppFeedback.warning(
        context,
        'الكمية المتاحة من ${widget.product.name} هي ${widget.product.stock} فقط',
      );
      return;
    }

    setState(() => _busy = true);
    final ok = await state.setCartQuantity(item, next);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      AppFeedback.error(
        context,
        state.lastError ?? 'تعذر تحديث الكمية، حاول مرة أخرى',
        actionLabel: 'إعادة المحاولة',
        onAction: () => _change(delta),
      );
      return;
    }
    if (next <= 0) {
      AppFeedback.info(
        context,
        'أُزيل ${widget.product.name} من السلة',
        actionLabel: 'تراجع',
        onAction: _restore,
      );
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final state = context.read<AppState>();
    final item = state.cartItemFor(widget.product);
    if (item != null) return;
    setState(() => _busy = true);
    final ok = await state.addToCart(widget.product);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      AppFeedback.success(
          context, 'تمت استعادة ${widget.product.name} إلى السلة');
    } else {
      AppFeedback.error(
        context,
        state.lastError ?? 'تعذر استعادة المنتج، حاول مرة أخرى',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final item = state.cartItemFor(widget.product);
    final quantity = item?.quantity ?? 0;

    if (quantity <= 0) {
      if (!widget.showAddButton) return const SizedBox.shrink();
      final canAdd = widget.product.inStock && !_busy;
      final side = widget.mini ? 32.0 : 34.0;
      return Semantics(
        button: true,
        label: widget.product.inStock
            ? 'أضف ${widget.product.name} إلى السلة'
            : '${widget.product.name} غير متوفر',
        child: InkWell(
          onTap: canAdd ? _add : null,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: widget.mini ? 40 : 44,
            height: widget.mini ? 40 : 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: side,
                height: side,
                decoration: BoxDecoration(
                  color: widget.product.inStock ? null : AppColors.line,
                  gradient: widget.product.inStock
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryLight,
                            AppColors.primaryDark,
                          ],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: widget.product.inStock
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.26),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        widget.product.inStock
                            ? Icons.add_rounded
                            : Icons.remove_shopping_cart_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'كمية ${widget.product.name} في السلة: $quantity',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: _busy ? 0.6 : 1,
        child: QuantityStepper(
          value: quantity,
          mini: widget.mini,
          onMinus: () => _change(-1),
          onPlus: () => _change(1),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  final bool compact;

  const StatusChip({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final info = OrderStatusInfo.of(status);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(status),
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10, vertical: compact ? 5 : 6),
        decoration: BoxDecoration(
          color: info.soft,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: info.color.withOpacity(0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(info.icon, size: compact ? 13 : 14, color: info.textColor),
            const SizedBox(width: 4),
            Text(
              info.label,
              style: TextStyle(
                fontSize: compact ? 12 : 12.5,
                fontWeight: FontWeight.w700,
                color: info.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductImage extends StatelessWidget {
  final Product product;
  final double? width;
  final double? height;
  final BorderRadius? radius;
  final BoxFit fit;
  final double iconSize;

  const ProductImage({
    super.key,
    required this.product,
    this.width,
    this.height,
    this.radius,
    this.fit = BoxFit.cover,
    this.iconSize = 38,
  });

  static IconData _iconFor(Product product) {
    final name = product.name.toLowerCase();
    bool has(List<String> words) => words.any(name.contains);
    if (has(
        ['حقن', 'أمبول', 'امبول', 'فيال', 'إنسولين', 'انسولين', 'injection'])) {
      return Icons.vaccines_rounded;
    }
    if (has(['بخاخ', 'استنشاق', 'رذاذ', 'spray', 'inhaler'])) {
      return Icons.air_rounded;
    }
    if (has(['قطرة', 'قطرات', 'نقط', 'drops'])) {
      return Icons.water_drop_rounded;
    }
    if (has(['شراب', 'معلق', 'سائل', 'syrup', 'suspension'])) {
      return Icons.medication_liquid_rounded;
    }
    if (has(['كريم', 'مرهم', 'جل', 'لوشن', 'cream', 'ointment', 'lotion'])) {
      return Icons.healing_rounded;
    }
    if (has(['شاش', 'ضماد', 'لاصق', 'bandage', 'gauze'])) {
      return Icons.medical_services_rounded;
    }
    if (has(['فيتامين', 'vitamin', 'حديد', 'كالسيوم', 'zinc'])) {
      return Icons.eco_rounded;
    }
    if (has(['مطهر', 'معقم', 'كحول', 'كمامة', 'mask', 'sanitizer'])) {
      return Icons.sanitizer_rounded;
    }
    if (has(['حبوب', 'أقراص', 'اقراص', 'كبسول', 'tablet', 'capsule'])) {
      return Icons.medication_rounded;
    }
    return AppCategories.iconFor(product.category);
  }

  static const _categoryPalette = <String, (Color, Color, Color)>{
    'مسكنات': (Color(0xFFEAF4FF), Color(0xFFD7E9FB), Color(0xFF1C6090)),
    'فيتامينات': (Color(0xFFEAF8F1), Color(0xFFD8EFE4), Color(0xFF0E7C5A)),
    'العناية بالبشرة': (
      Color(0xFFFBEFF2),
      Color(0xFFF6DDE5),
      Color(0xFFC96C8A)
    ),
    'الأم والطفل': (Color(0xFFF4F0FB), Color(0xFFE8DFF7), Color(0xFF7A5CC7)),
    'السكري': (Color(0xFFEDF6FD), Color(0xFFDCECF8), Color(0xFF2E7DAF)),
    'القلب والضغط': (Color(0xFFFDEEEE), Color(0xFFF8DCDC), Color(0xFFD45B5B)),
    'الجهاز التنفسي': (Color(0xFFEEF6FD), Color(0xFFDDEAF8), Color(0xFF4C8FCB)),
    'مضادات حيوية': (Color(0xFFFFF8E8), Color(0xFFFBEEC8), Color(0xFFB77900)),
    'الهضم والمعدة': (Color(0xFFEEF9F3), Color(0xFFDDF1E7), Color(0xFF1E9E6A)),
    'الحساسية': (Color(0xFFF1F7F0), Color(0xFFE1EEE0), Color(0xFF5B8E5A)),
  };

  @override
  Widget build(BuildContext context) {
    final borderRadius = radius ?? BorderRadius.circular(16);
    final palette = _categoryPalette[product.category] ??
        (AppColors.ice, AppColors.iceDeep, AppColors.primary);
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [palette.$1, palette.$2, Colors.white],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -18,
            left: -10,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: palette.$3.withOpacity(0.06)),
            ),
          ),
          Positioned(
            bottom: -20,
            right: -8,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.55)),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: iconSize * 1.35,
                  height: iconSize * 1.35,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.82),
                    borderRadius: BorderRadius.circular(iconSize * 0.42),
                    border: Border.all(color: palette.$3.withOpacity(0.12)),
                    boxShadow: [
                      BoxShadow(
                        color: palette.$3.withOpacity(0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _iconFor(product),
                    size: iconSize * 0.72,
                    color: palette.$3,
                  ),
                ),
                if (iconSize >= 24) ...[
                  SizedBox(height: iconSize * 0.16),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: iconSize * 2.9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.72),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: palette.$3.withOpacity(0.08),
                        ),
                      ),
                      child: Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: (iconSize * 0.23).clamp(8.5, 11.5),
                          fontWeight: FontWeight.w700,
                          color: palette.$3.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    final rawUrl = product.imageUrl?.trim();
    final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
    final url = (uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.isNotEmpty)
        ? rawUrl
        : null;
    if (url == null || url.isEmpty) {
      return ClipRRect(borderRadius: borderRadius, child: fallback);
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth =
        width != null && width!.isFinite ? (width! * dpr).round() : null;
    final cacheHeight = (width == null && height != null && height!.isFinite)
        ? (height! * dpr).round()
        : null;

    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => fallback,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.ice,
            child: const Center(
              child: SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onViewCart;
  final bool horizontal;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onViewCart,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    return horizontal ? _horizontal(context) : _vertical(context);
  }

  Widget _vertical(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 118,
                width: double.infinity,
                child: ProductImage(
                  product: product,
                  iconSize: 46,
                  radius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
              ),
              if (product.requiresPrescription)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(7),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.description_rounded,
                        size: 13, color: AppColors.coral),
                  ),
                ),
              if (product.oldPrice > product.price && product.price > 0)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.coralText,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.coral.withOpacity(0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      'خصم ${((1 - product.price / product.oldPrice) * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink),
                ),
                const SizedBox(height: 3),
                Text(product.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.grayLight)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatMoney(product.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    ProductCartControl(
                      product: product,
                      mini: true,
                      onViewCart: onViewCart,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _horizontal(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: ProductImage(
              product: product,
              radius: BorderRadius.circular(14),
              iconSize: 34,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(formatMoney(product.price),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
              ],
            ),
          ),
          ProductCartControl(
            product: product,
            mini: true,
            onViewCart: onViewCart,
          ),
        ],
      ),
    );
  }
}

class CategoryTile extends StatelessWidget {
  final String category;
  final VoidCallback? onTap;

  const CategoryTile({super.key, required this.category, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.ice,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(AppCategories.iconFor(category),
                    size: 24, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Text(
                category,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5,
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

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.grayLight),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(fontSize: 13, color: AppColors.gray)),
          const Spacer(),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.ink)),
          ),
        ],
      ),
    );
  }
}

class AppAvatar extends StatelessWidget {
  final String name;
  final double size;

  const AppAvatar({super.key, required this.name, this.size = 54});

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? 'ع'
        : (parts.length == 1
            ? parts.first.substring(0, 1)
            : '${parts[0].substring(0, 1)}${parts[1].substring(0, 1)}');
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.ice,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool light;

  const AppLogo({
    super.key,
    this.size = 48,
    this.showText = true,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(
          color: light
              ? Colors.white.withOpacity(0.35)
              : AppColors.goldLight.withOpacity(0.55),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.035),
        child: Image.asset(
          'assets/images/pharmacy_logo.jpg',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (context, error, stackTrace) => _fallbackMark(),
        ),
      ),
    );
    if (!showText) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'العلا فارما',
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                color: light ? Colors.white : AppColors.ink,
              ),
            ),
            Text(
              'AL-OLA PHARMACY',
              style: TextStyle(
                fontSize: size * 0.17,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w500,
                color: light ? Colors.white70 : AppColors.grayLight,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _fallbackMark() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primaryLight, AppColors.primaryDark],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.local_pharmacy_rounded,
            color: Colors.white,
            size: size * 0.56,
          ),
          Positioned(
            top: size * 0.13,
            right: size * 0.13,
            child: Container(
              width: size * 0.13,
              height: size * 0.13,
              decoration: const BoxDecoration(
                color: AppColors.goldLight,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? iconBackground;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.iconBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBackground ?? AppColors.ice,
                  borderRadius: BorderRadius.circular(12),
                ),
                child:
                    Icon(icon, size: 21, color: iconColor ?? AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.grayLight)),
                    ],
                  ],
                ),
              ),
              trailing ??
                  const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 14, color: AppColors.grayLight),
            ],
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;
  final IconData? icon;

  const Pill({
    super.key,
    required this.text,
    this.color = AppColors.primary,
    this.background = AppColors.ice,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class AppBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;

  const AppBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
  });

  static const _items = [
    _NavItemData(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'الرئيسية',
    ),
    _NavItemData(
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'الأقسام',
    ),
    _NavItemData(
      icon: Icons.support_agent_outlined,
      activeIcon: Icons.support_agent_rounded,
      label: 'الصيدلاني',
    ),
    _NavItemData(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'طلباتي',
    ),
    _NavItemData(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'حسابي',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withOpacity(0.10),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: List.generate(_items.length, (i) {
            return Expanded(
              child: _NavTile(
                item: _items[i],
                selected: index == i,
                onTap: () {
                  HapticFeedback.lightImpact();
                  onChanged(i);
                },
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _NavTile extends StatelessWidget {
  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? const [AppColors.primaryLight, AppColors.primaryDark]
                  : const [Colors.transparent, Colors.transparent],
            ),
            borderRadius: BorderRadius.circular(19),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? AppColors.primary.withOpacity(0.28)
                    : Colors.transparent,
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 23,
                  color: selected ? Colors.white : AppColors.gray,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.grayLight,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
