import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Clean circular emblem rendering `assets/branding/logo.png` without distortion.
/// Uses a crisp white circular frame so the opaque white stamp blends naturally
/// on warm paper, tinted, or dark surfaces.
class LogoBadge extends StatelessWidget {
  final double size;
  final bool showBorder;

  const LogoBadge({
    super.key,
    this.size = 56,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(color: AppColors.border, width: 1.2)
            : null,
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/branding/logo.png',
          fit: BoxFit.contain,
          semanticLabel: 'Revision Bible Study emblem',
          errorBuilder: (_, __, ___) => Center(
            child: Icon(
              Icons.menu_book_outlined,
              size: size * 0.45,
              color: AppColors.crimson,
            ),
          ),
        ),
      ),
    );
  }
}
