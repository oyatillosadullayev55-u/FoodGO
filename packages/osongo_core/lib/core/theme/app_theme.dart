import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  /// Karta va katta elementlar burchagi (Stitch: rounded-lg).
  static const double radius = 16;

  /// Kiritish maydonlari va ro'yxat qatorlari.
  static const double fieldRadius = 12;

  /// Plus Jakarta Sans: osongo_core paketi ichida.
  static const fontFamily = 'packages/osongo_core/PlusJakartaSans';

  static ThemeData get light => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      tertiary: AppColors.success,
      surface: Colors.white,
      onSurface: AppColors.dark,
      onSurfaceVariant: AppColors.grey,
      outline: AppColors.borderLight,
      outlineVariant: AppColors.cardBorder,
      error: AppColors.error,
    ),
    scaffoldBg: AppColors.scaffold,
    fieldFill: AppColors.field,
    isDark: false,
  );

  static ThemeData get dark => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.secondary,
      surface: AppColors.darkSurface,
      onSurface: Colors.white,
      onSurfaceVariant: AppColors.greyMuted,
      outline: AppColors.darkSurfaceElevated,
      outlineVariant: AppColors.darkSurfaceElevated,
      error: AppColors.error,
    ),
    scaffoldBg: AppColors.darkBg,
    fieldFill: AppColors.darkSurfaceElevated,
    isDark: true,
  );

  static ThemeData _build(
    ColorScheme scheme, {
    required Color scaffoldBg,
    required Color fieldFill,
    required bool isDark,
  }) {
    final text = isDark ? Colors.white : AppColors.dark;
    final fieldBorder = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.borderLight;
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerTheme: DividerThemeData(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.cardBorder,
        thickness: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: isDark
              ? BorderSide.none
              : const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size(0, 44),
          shape: const StadiumBorder(),
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? Colors.white : AppColors.primary,
          backgroundColor: isDark ? null : AppColors.primarySoft,
          minimumSize: const Size(0, 44),
          side: BorderSide(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.primaryBorder,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark
              ? AppColors.primaryBorder
              : AppColors.secondary,
          textStyle: buttonText.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        shape: StadiumBorder(),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: AppColors.primary,
        labelColor: isDark ? Colors.white : AppColors.primary,
        unselectedLabelColor: AppColors.grey,
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: AppColors.primary,
        backgroundColor: isDark ? fieldFill : AppColors.greyLight,
        side: BorderSide.none,
        showCheckmark: false,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : AppColors.chipText,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        hintStyle: const TextStyle(color: AppColors.grey, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: outline(fieldBorder),
        enabledBorder: outline(fieldBorder),
        focusedBorder: outline(AppColors.secondary, 1.5),
        errorBorder: outline(AppColors.error),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.dark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.primarySoft,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        height: 66,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? (isDark ? Colors.white : AppColors.primary)
                : AppColors.greyMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected
                ? (isDark ? Colors.white : AppColors.primary)
                : AppColors.greyMuted,
            size: 24,
          );
        }),
      ),
    );
  }
}
