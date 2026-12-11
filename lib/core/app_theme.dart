import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppColors {
  static const primary = Color(0xFF1C6090);
  static const primaryDark = Color(0xFF004A75);
  static const primaryLight = Color(0xFF2F7FB5);
  static const ice = Color(0xFFE8F2FF);
  static const iceDeep = Color(0xFFD3E6FA);
  static const coral = Color(0xFFFF7A59);
  static const coralSoft = Color(0xFFFFE9E3);
  static const coralText = Color(0xFFB23A1E);
  static const gold = Color(0xFFC99A4B);
  static const goldLight = Color(0xFFE8C98A);
  static const goldSoft = Color(0xFFFBF3E4);
  static const navy = Color(0xFF071B2C);
  static const ink = Color(0xFF161C23);
  static const gray = Color(0xFF5F6773);
  static const grayLight = Color(0xFF6B7280);
  static const line = Color(0xFFE5EAF2);
  static const bg = Color(0xFFF8F9FE);
  static const white = Color(0xFFFFFFFF);
  static const success = Color(0xFF1E9E6A);
  static const successSoft = Color(0xFFE4F6EE);
  static const successText = Color(0xFF0F6B47);
  static const warning = Color(0xFFB77900);
  static const warningSoft = Color(0xFFFFF4DC);
  static const warningText = Color(0xFF8A5A00);
  static const danger = Color(0xFFD64545);
  static const dangerSoft = Color(0xFFFDE8E8);
  static const dangerText = Color(0xFFA32F2F);
  static const navyDeep = Color(0xFF04182A);
  static const navySoft = Color(0xFF0C3049);
  static const mint = Color(0xFF0E7C5A);
  static const mintSoft = Color(0xFFDDF4EA);
  static const sky = Color(0xFF4FA3D8);
  static const skySoft = Color(0xFFE4F3FC);
}

class AppGradients {
  static const night = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF06283F), AppColors.primaryDark, Color(0xFF0B3E60)],
  );

  static const nightSoft = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0A3450), AppColors.primary],
  );

  static const ice = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFF4F9FF), AppColors.ice, Color(0xFFDCEBFA)],
  );

  static const mint = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFE9F9F2), AppColors.mintSoft],
  );

  static const coral = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFF3EF), AppColors.coralSoft],
  );

  static const gold = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFF9EC), AppColors.goldSoft],
  );
}

class AppShadows {
  static const card = [
    BoxShadow(
      color: Color(0x0D0B1B2A),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  static const floating = [
    BoxShadow(
      color: Color(0x1A0B1B2A),
      blurRadius: 34,
      offset: Offset(0, 16),
    ),
  ];

  static const primary = [
    BoxShadow(
      color: Color(0x3D1C6090),
      blurRadius: 24,
      offset: Offset(0, 12),
    ),
  ];
}

class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.ice,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.coral,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.coralSoft,
      onSecondaryContainer: Color(0xFF8C2C17),
      tertiary: AppColors.primaryLight,
      onTertiary: Colors.white,
      background: AppColors.bg,
      onBackground: AppColors.ink,
      surface: Colors.white,
      onSurface: AppColors.ink,
      surfaceVariant: AppColors.ice,
      onSurfaceVariant: AppColors.gray,
      error: AppColors.danger,
      onError: Colors.white,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: 'IBMPlexSansArabic',
      scaffoldBackgroundColor: AppColors.bg,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            fontFamily: 'IBMPlexSansArabic',
            bodyColor: AppColors.ink,
            displayColor: AppColors.ink,
          )
          .copyWith(
            displaySmall: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: AppColors.ink),
            headlineMedium: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: AppColors.ink),
            headlineSmall: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: AppColors.ink),
            titleLarge: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: AppColors.ink),
            titleMedium: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppColors.ink),
            bodyLarge: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                height: 1.6,
                color: AppColors.ink),
            bodyMedium: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                height: 1.6,
                color: AppColors.gray),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.ink),
        titleTextStyle: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.grayLight,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.iceDeep),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(
            color: AppColors.grayLight,
            fontSize: 14,
            fontWeight: FontWeight.w400),
        labelStyle: const TextStyle(color: AppColors.gray, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        prefixIconColor: AppColors.gray,
        suffixIconColor: AppColors.gray,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.ice,
        side: const BorderSide(color: AppColors.line),
        labelStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.ink,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.ice,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const IconThemeData(color: AppColors.primary, size: 24);
          }
          return const IconThemeData(color: AppColors.grayLight, size: 24);
        }),
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          final selected = states.contains(MaterialState.selected);
          return TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.grayLight,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          color: Colors.white,
          fontSize: 13.5,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 10,
        insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 24,
        shadowColor: AppColors.navy.withOpacity(0.32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        titleTextStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 18,
          height: 1.4,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 13,
          height: 1.65,
          fontWeight: FontWeight.w500,
          color: AppColors.gray,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primary),
      checkboxTheme: CheckboxThemeData(
        fillColor: MaterialStateProperty.resolveWith((states) =>
            states.contains(MaterialState.selected)
                ? AppColors.primary
                : Colors.transparent),
        side: const BorderSide(color: AppColors.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((states) =>
            states.contains(MaterialState.selected)
                ? Colors.white
                : AppColors.grayLight),
        trackColor: MaterialStateProperty.resolveWith((states) =>
            states.contains(MaterialState.selected)
                ? AppColors.primary
                : AppColors.line),
      ),
    );
  }
}

String formatMoney(num value) {
  final text = NumberFormat('#,##0', 'en').format(value.round());
  return '$text ر.ي';
}

String formatDate(String iso) {
  try {
    final date = DateTime.parse(iso);
    return DateFormat('yyyy/MM/dd', 'en').format(date);
  } catch (_) {
    return iso;
  }
}

String formatDateTime(String iso) {
  try {
    final date = DateTime.parse(iso);
    return DateFormat('yyyy/MM/dd - HH:mm', 'en').format(date);
  } catch (_) {
    return iso;
  }
}

String formatTime(DateTime date) {
  return DateFormat('HH:mm', 'en').format(date);
}

class AppCategories {
  static const all = 'الكل';
  static const list = <String>[
    'مسكنات',
    'فيتامينات',
    'العناية بالبشرة',
    'الأم والطفل',
    'السكري',
    'القلب والضغط',
    'الجهاز التنفسي',
    'مضادات حيوية',
    'الهضم والمعدة',
    'الحساسية',
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'مسكنات':
        return Icons.healing_rounded;
      case 'فيتامينات':
        return Icons.eco_rounded;
      case 'العناية بالبشرة':
        return Icons.spa_rounded;
      case 'الأم والطفل':
        return Icons.child_friendly_rounded;
      case 'السكري':
        return Icons.bloodtype_rounded;
      case 'القلب والضغط':
        return Icons.favorite_rounded;
      case 'الجهاز التنفسي':
        return Icons.air_rounded;
      case 'مضادات حيوية':
        return Icons.coronavirus_rounded;
      case 'الهضم والمعدة':
        return Icons.local_dining_rounded;
      case 'الحساسية':
        return Icons.local_florist_rounded;
      default:
        return Icons.medication_rounded;
    }
  }
}

class OrderStatusInfo {
  final String label;
  final Color color;
  final Color soft;
  final Color textColor;
  final IconData icon;

  const OrderStatusInfo(
    this.label,
    this.color,
    this.soft,
    this.icon, {
    Color? textColor,
  }) : textColor = textColor ?? color;

  static OrderStatusInfo of(String status) {
    switch (status) {
      case 'pending':
        return const OrderStatusInfo(
          'بانتظار التأكيد',
          AppColors.warning,
          AppColors.warningSoft,
          Icons.schedule_rounded,
          textColor: AppColors.warningText,
        );
      case 'confirmed':
        return const OrderStatusInfo(
          'تم التأكيد',
          AppColors.primary,
          AppColors.ice,
          Icons.verified_rounded,
          textColor: AppColors.primaryDark,
        );
      case 'preparing':
        return const OrderStatusInfo(
          'قيد التجهيز',
          AppColors.primary,
          AppColors.ice,
          Icons.inventory_2_rounded,
          textColor: AppColors.primaryDark,
        );
      case 'shipped':
        return const OrderStatusInfo(
          'في الطريق',
          AppColors.coral,
          AppColors.coralSoft,
          Icons.local_shipping_rounded,
          textColor: AppColors.coralText,
        );
      case 'delivered':
        return const OrderStatusInfo(
          'تم التسليم',
          AppColors.success,
          AppColors.successSoft,
          Icons.check_circle_rounded,
          textColor: AppColors.successText,
        );
      case 'cancelled':
        return const OrderStatusInfo(
          'ملغي',
          AppColors.danger,
          AppColors.dangerSoft,
          Icons.cancel_rounded,
          textColor: AppColors.dangerText,
        );
      default:
        return const OrderStatusInfo(
          'قيد المعالجة',
          AppColors.primary,
          AppColors.ice,
          Icons.schedule_rounded,
          textColor: AppColors.primaryDark,
        );
    }
  }
}
