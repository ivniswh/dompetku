import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Kartu bergaya glassmorphism: blur latar, tepi tipis, bayangan lembut.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.onTap,
    this.gradient,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final br = BorderRadius.circular(radius);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: br,
          boxShadow: [BoxShadow(color: p.shadow, blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: br,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: gradient == null
                    ? p.surface.withOpacity(p.isDark ? 0.72 : 0.94)
                    : null,
                gradient: gradient,
                borderRadius: br,
                border: Border.all(color: borderColor ?? p.border),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
