import 'package:flutter/material.dart';

/// Palet desain bergaya Flutter Healthcare (Clinical Brief):
/// permukaan bersih off-white mint, kartu putih lembut berbingkai halus,
/// aksen hijau emerald klinis, serta banner peringatan koral lembut.
class HealthcareColors {
  static const Color background = Color(0xFFF3F7F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF7FAF9);
  static const Color border = Color(0xFFE3ECE9);

  static const Color primary = Color(0xFF2B6E57);
  static const Color primaryDark = Color(0xFF1A4B3A);
  static const Color primarySoft = Color(0xFFDCEEE7);
  static const Color primaryTint = Color(0xFFEDF6F3);

  static const Color alertBg = Color(0xFFFBECE9);
  static const Color alertBorder = Color(0xFFF3CFC8);
  static const Color alertFg = Color(0xFFB33A2E);

  static const Color warningBg = Color(0xFFFEF6E7);
  static const Color warningBorder = Color(0xFFF5DFB5);
  static const Color warningFg = Color(0xFF9A6112);

  static const Color infoBg = Color(0xFFEAF3FB);
  static const Color infoBorder = Color(0xFFCDE1F5);
  static const Color infoFg = Color(0xFF1E5A8A);

  static const Color textPrimary = Color(0xFF162622);
  static const Color textSecondary = Color(0xFF5D716B);
  static const Color textMuted = Color(0xFF8A9D97);
}

class HealthcareTheme {
  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: HealthcareColors.primary,
        primary: HealthcareColors.primary,
        onPrimary: Colors.white,
        primaryContainer: HealthcareColors.primarySoft,
        onPrimaryContainer: HealthcareColors.primaryDark,
        secondary: const Color(0xFF3E8C73),
        surface: HealthcareColors.surface,
        onSurface: HealthcareColors.textPrimary,
        error: HealthcareColors.alertFg,
      ),
      scaffoldBackgroundColor: HealthcareColors.background,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: HealthcareColors.background,
        foregroundColor: HealthcareColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: HealthcareColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: HealthcareColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: HealthcareColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HealthcareColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle: const TextStyle(
          color: HealthcareColors.textMuted,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          color: HealthcareColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HealthcareColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HealthcareColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HealthcareColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HealthcareColors.alertFg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HealthcareColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HealthcareColors.primaryDark,
          backgroundColor: HealthcareColors.surface,
          side: const BorderSide(color: HealthcareColors.border),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: HealthcareColors.surfaceSubtle,
        selectedColor: HealthcareColors.primarySoft,
        side: const BorderSide(color: HealthcareColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: HealthcareColors.textPrimary,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: HealthcareColors.border,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: HealthcareColors.surface,
        elevation: 0,
        height: 70,
        indicatorColor: HealthcareColors.primarySoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? HealthcareColors.primaryDark
                : HealthcareColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? HealthcareColors.primaryDark
                : HealthcareColors.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: HealthcareColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
