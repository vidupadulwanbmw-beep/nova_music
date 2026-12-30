import 'package:material_ui/material_ui.dart';

/// Color tokens for the Nova Music AMOLED dark theme.
abstract final class AppColors {
  /// Pure black background for AMOLED displays.
  static const Color amoledBlack = Color(0xFF000000);

  /// Slightly elevated surface for bottom sheets and navigation chrome.
  static const Color surfaceElevated = Color(0xFF0B0B10);

  /// Card base surface behind glassmorphism layers.
  static const Color surfaceCard = Color(0xFF14141E);

  /// Vibrant primary accent color.
  static const Color accent = Color(0xFF8B5CF6);

  /// Secondary cyan glow used for subtle gradients and active highlights.
  static const Color accentGlow = Color(0xFF22D3EE);

  /// Soft translucent fill for glassmorphism cards.
  static const Color glassFill = Color(0x14FFFFFF);

  /// Stronger translucent fill for highlighted glass controls.
  static const Color glassFillElevated = Color(0x22FFFFFF);

  /// Subtle hairline border for glassmorphism containers.
  static const Color glassBorder = Color(0x24FFFFFF);

  /// Accent-tinted border for active glass elements.
  static const Color glassAccentBorder = Color(0x558B5CF6);

  /// Primary readable text on dark surfaces.
  static const Color textPrimary = Color(0xFFF8FAFC);

  /// Secondary muted text for subtitles, artists, and timestamps.
  static const Color textSecondary = Color(0xFF94A3B8);

  /// Subtle tertiary text for placeholders and hints.
  static const Color textTertiary = Color(0xFF64748B);

  /// Divider and inactive track color.
  static const Color divider = Color(0x1FFFFFFF);

  /// Error highlight color.
  static const Color error = Color(0xFFEF4444);

  /// Primary accent gradient for artwork fallbacks and badges.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[accent, accentGlow],
  );
}
