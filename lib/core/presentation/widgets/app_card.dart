import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

/// Shared borderless card. Surface contrast and spacing define hierarchy;
/// the original preset retains its existing soft shadow.
class AppCard extends StatelessWidget {
  final Widget? child;
  final Color? color;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    this.child,
    this.color,
    this.borderRadius = Dimens.radiusL,
    this.padding,
    this.width,
    this.height,
    this.onTap,
    // Legacy callers may still pass this flag. Cards are always borderless.
    bool bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final design = AppDesignTokens.of(context);
    final radius = BorderRadius.circular(design.radiusFor(borderRadius));
    final content = Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: design.isOriginal ? [
          BoxShadow(color: palette.shadow, blurRadius: 18, offset: const Offset(0, 6)),
        ] : const [],
      ),
      child: Material(
        color: color ?? palette.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(borderRadius: radius, onTap: onTap, child: content),
      ),
    );
  }
}
