import 'package:flutter/material.dart';
import '../theme/healthcare_theme.dart';

class GreetingHelper {
  static String greetingForHour(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  static IconData iconForHour(int hour) {
    if (hour >= 4 && hour < 11) return Icons.wb_sunny_outlined;
    if (hour >= 11 && hour < 15) return Icons.light_mode_outlined;
    if (hour >= 15 && hour < 18) return Icons.wb_twilight_outlined;
    return Icons.nights_stay_outlined;
  }

  static String currentGreeting() => greetingForHour(DateTime.now().hour);

  static IconData currentIcon() => iconForHour(DateTime.now().hour);
}

class HealthcareCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  const HealthcareCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color ?? HealthcareColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: borderColor ?? HealthcareColors.border,
        width: 1,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A162622),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        padding: padding,
        child: child,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: decoration,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

enum BannerTone { alert, warning, info, success }

/// Terinspirasi langsung dari `SafetyBanner` pada referensi UI Flutter Healthcare.
class SafetyBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final BannerTone tone;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SafetyBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.tone = BannerTone.alert,
    this.icon,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg, defaultIcon) = switch (tone) {
      BannerTone.alert => (
          HealthcareColors.alertBg,
          HealthcareColors.alertBorder,
          HealthcareColors.alertFg,
          Icons.warning_amber_rounded,
        ),
      BannerTone.warning => (
          HealthcareColors.warningBg,
          HealthcareColors.warningBorder,
          HealthcareColors.warningFg,
          Icons.info_outline_rounded,
        ),
      BannerTone.info => (
          HealthcareColors.infoBg,
          HealthcareColors.infoBorder,
          HealthcareColors.infoFg,
          Icons.system_update_alt_rounded,
        ),
      BannerTone.success => (
          HealthcareColors.primaryTint,
          HealthcareColors.primarySoft,
          HealthcareColors.primaryDark,
          Icons.verified_outlined,
        ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon ?? defaultIcon, color: fg, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: fg.withValues(alpha: 0.85),
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MetricCellData {
  final String label;
  final String value;
  final String unit;

  const MetricCellData({
    required this.label,
    required this.value,
    required this.unit,
  });
}

/// Terinspirasi langsung dari `MeasurementRow` pada referensi UI Flutter Healthcare.
class MeasurementRowCard extends StatelessWidget {
  final List<MetricCellData> metrics;

  const MeasurementRowCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return HealthcareCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      child: Row(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: HealthcareColors.border,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metrics[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: HealthcareColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    metrics[i].value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: HealthcareColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metrics[i].unit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: HealthcareColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HealthcarePillBadge extends StatelessWidget {
  final String text;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;

  const HealthcarePillBadge({
    super.key,
    required this.text,
    this.backgroundColor,
    this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? HealthcareColors.primarySoft;
    final fg = textColor ?? HealthcareColors.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class HealthcareSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const HealthcareSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: HealthcareColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
