import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';

/// A subtle glassmorphism card designed for AMOLED dark surfaces.
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    super.key,
    this.padding,
    this.margin,
    this.borderRadius = AppConstants.cardRadius,
    this.blurSigma = 14,
    this.backgroundColor = AppColors.glassFill,
    this.borderColor = AppColors.glassBorder,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    Widget inner = Padding(
      padding: padding ?? const EdgeInsets.all(14),
      child: child,
    );

    if (onTap != null) {
      inner = InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: inner,
      );
    }

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: inner,
            ),
          ),
        ),
      ),
    );
  }
}
