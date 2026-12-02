import 'package:flutter/material.dart';

/// Palet desain modern lembut bergaya Healthcare × Super-App:
/// latar kabut bersih lembut, kartu putih mengambang dengan sudut membulat besar,
/// aksen hijau emerald-teal khas PKK Digital, dan sentuhan warna pastel lembut.
class HealthcareColors {
  static const Color background = Color(0xFFF6F8F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF3F6F7);
  static const Color border = Color(0xFFEAEFF1);

  static const Color primary = Color(0xFF1F7A61);
  static const Color primaryLight = Color(0xFF2E9478);
  static const Color primaryDark = Color(0xFF134D3D);
  static const Color primarySoft = Color(0xFFE0F3EC);
  static const Color primaryTint = Color(0xFFF0FAF6);

  // Pastel lembut untuk kartu & ikon layanan
  static const Color pastelMint = Color(0xFFE4F5EE);
  static const Color pastelSky = Color(0xFFE8F2FC);
  static const Color pastelPeach = Color(0xFFFDF1E6);
  static const Color pastelLavender = Color(0xFFF1ECFA);
  static const Color pastelRose = Color(0xFFFCECEF);

  static const Color alertBg = Color(0xFFFDF0EE);
  static const Color alertBorder = Color(0xFFF6D5D0);
  static const Color alertFg = Color(0xFFB83B2E);

  static const Color warningBg = Color(0xFFFEF7E8);
  static const Color warningBorder = Color(0xFFF7E2BA);
  static const Color warningFg = Color(0xFF9C6314);

  static const Color infoBg = Color(0xFFEBF4FD);
  static const Color infoBorder = Color(0xFFD0E4F8);
  static const Color infoFg = Color(0xFF1D5E94);

  static const Color textPrimary = Color(0xFF152420);
  static const Color textSecondary = Color(0xFF5D6F6A);
  static const Color textMuted = Color(0xFF8C9C97);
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
        secondary: HealthcareColors.primaryLight,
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
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: HealthcareColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: HealthcareColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HealthcareColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(
          color: HealthcareColors.textMuted,
          fontSize: 13.5,
        ),
        labelStyle: const TextStyle(
          color: HealthcareColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: HealthcareColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: HealthcareColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: HealthcareColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: HealthcareColors.alertFg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HealthcareColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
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
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: HealthcareColors.surface,
        selectedColor: HealthcareColors.primarySoft,
        side: const BorderSide(color: HealthcareColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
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
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
                ? HealthcareColors.primary
                : HealthcareColors.textMuted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: HealthcareColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
