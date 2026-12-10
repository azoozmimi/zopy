import 'package:flutter/material.dart';
import '../../widgets/empty_state_widget.dart';

/// Design System for UsiTask Application
/// Provides consistent theming, typography, spacing, and reusable components

/// Color Palette - Primary academic colors
class AppColors {
  // Primary colors - University theme
  static const Color primaryDark = Color(0xFF1E3A5F); // Dark navy
  static const Color primaryMedium = Color(0xFF1E56A0); // Primary blue
  static const Color primaryLight = Color(0xFFD6EAF8); // Light blue background
  static const Color primaryAccent = Color(0xFF2A78E5); // Accent blue

  // Secondary colors
  static const Color secondaryDark = Color(0xFF00A651); // Green
  static const Color secondaryLight = Color(0xFFE8F5E9); // Light green

  // Alert/Warning colors
  static const Color warningDark = Color(0xFFD32F2F); // Red dark
  static const Color warningLight = Color(0xFFFDEDEC); // Light red
  static const Color warningMedium = Color(0xFFFBCEB1); // Light orange

  // Neutral colors
  static const Color neutralDarkest = Color(0xFF212121);
  static const Color neutralDark = Color(0xFF333333);
  static const Color neutralMedium = Color(0xFF666666);
  static const Color neutralLight = Color(0xFFB0B0B0);
  static const Color neutralLightest = Color(0xFFE0E0E0);
  static const Color neutralWhite = Color(0xFFFFFFFF);

  // Background colors
  static const Color backgroundScaffold = Color(0xFFF5F7FA);
  static const Color backgroundCard = Color(0xFFFFFFFF);
  static const Color backgroundPage = Color(0xFFF8FAFC);

  static const LinearGradient academicGradient = LinearGradient(
    colors: [Color(0xFF1E56A0), Color(0xFF122B63)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
}

/// Typographic Scale - Consistent typography
class AppTypography {
  static const TextStyle displayLarge = TextStyle(
    fontSize: 57,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    height: 1.0,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 45,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    height: 1.0,
  );

  static const TextStyle displaySmall = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    height: 1.0,
  );

  // Headline sizes
  static const TextStyle headlineLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    height: 1.25,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 1.25,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 1.25,
  );

  // Title sizes
  static const TextStyle titleLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 1.25,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
    height: 1.5,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.5,
  );

  // Body sizes
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    height: 1.4,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    height: 1.3,
  );

  // Label sizes
  static const TextStyle labelLarge = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.normal,
    height: 1.43,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.normal,
    height: 1.37,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.normal,
    height: 1.33,
  );
}

/// Spacing System - Consistent spacing
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

/// Border Radius - Consistent rounded corners
class AppBorderRadius {
  static const double small = 8.0;
  static const double medium = 12.0;
  static const double large = 16.0;
  static const double pill = 20.0;
  static const double circle = 100.0;
}

/// Shadow Styles - Consistent elevation
class AppShadows {
  static const BoxShadow small = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );

  static const BoxShadow medium = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 8,
    offset: Offset(0, 2),
  );

  static const BoxShadow large = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 12,
    offset: Offset(0, 4),
  );
}

/// Typography helpers
extension TextStyleExtension on TextStyle {
  TextStyle scaleBy(double factor) {
    return copyWith(
      fontSize: (fontSize ?? 14.0) * factor,
      height: height != null ? height! * factor : null,
    );
  }
}

/// Reusable Card component with consistent styling
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;

  const AppCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      color: isDark ? theme.cardColor : AppColors.backgroundCard,
      elevation: 0,
      margin: margin ?? const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppBorderRadius.medium),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.md),
        child: child,
      ),
    );
  }
}

/// Reusable Elevated Button with consistent styling
class AppElevatedButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool enabled;
  final IconData? icon;
  final double? height;
  final double? minWidth;

  const AppElevatedButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.enabled = true,
    this.icon,
    this.height,
    this.minWidth,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = enabled && onPressed != null;

    return ElevatedButton(
      onPressed: isEnabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: isEnabled ? AppColors.primaryAccent : AppColors.neutralLight,
        foregroundColor: isEnabled ? AppColors.neutralWhite : AppColors.neutralDark,
        minimumSize: Size(minWidth ?? double.infinity, height ?? 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.pill),
        ),
        elevation: 0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            text,
            style: AppTypography.titleMedium.copyWith(
              color: isEnabled ? AppColors.neutralWhite : AppColors.neutralDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable Metric Card for dashboard stats
class AppMetricCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool showBorder;

  const AppMetricCard({
    super.key,
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    this.onTap,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      color: isDark ? theme.cardColor : AppColors.backgroundCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppBorderRadius.medium),
        side: showBorder
            ? BorderSide(color: color.withValues(alpha: 0.25))
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppBorderRadius.medium),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppBorderRadius.small),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: AppTypography.titleLarge.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact Quick Action button for dashboard quick navigation row
class AppQuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const AppQuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppBorderRadius.medium),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppBorderRadius.medium),
              ),
              child: Icon(icon, color: colorScheme.primary, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.labelMedium.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Helper to get localized gradient colors based on theme mode
extension GradientHelper on ThemeData {
  LinearGradient get academicGradient => AppColors.academicGradient;
}

/// Common app bar style
AppBar appBar({
  required String title,
  List<Widget>? actions,
  Widget? leading,
  bool centerTitle = true,
  Color? backgroundColor,
  bool elevation = false,
}) {
  return AppBar(
    title: Text(
      title,
      style: AppTypography.titleMedium.copyWith(
        color: AppColors.neutralWhite,
      ),
    ),
    centerTitle: centerTitle,
    backgroundColor: backgroundColor ?? AppColors.primaryDark,
    foregroundColor: AppColors.neutralWhite,
    elevation: elevation ? 2 : 0,
    actions: actions,
    leading: leading,
  );
}

/// Helper for error state widget
Widget errorState({
  required String title,
  required String subtitle,
  required VoidCallback onRetry,
  bool isArabic = false,
}) {
  return EmptyStateWidget(
    icon: Icons.error_outline,
    title: title,
    subtitle: subtitle,
    buttonText: isArabic ? 'إعادة المحاولة' : 'Retry',
    onButtonPressed: onRetry,
  );
}

/// Helper for loading state
Widget loadingState({
  required Widget child,
  bool fullScreen = false,
}) {
  if (fullScreen) {
    return const Center(child: CircularProgressIndicator());
  }
  return const Padding(
    padding: EdgeInsets.all(AppSpacing.lg),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// Helper for empty state widget
EmptyStateWidget emptyState({
  required IconData icon,
  required String title,
  required String subtitle,
  required String buttonText,
  required VoidCallback onButtonPressed,
}) {
  return EmptyStateWidget(
    icon: icon,
    title: title,
    subtitle: subtitle,
    buttonText: buttonText,
    onButtonPressed: onButtonPressed,
  );
}
