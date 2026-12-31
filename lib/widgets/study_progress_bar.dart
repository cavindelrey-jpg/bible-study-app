import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StudyProgressBar extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final double height;
  final Color? color;

  const StudyProgressBar({
    super.key,
    required this.progress,
    this.height = 6,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final fillColor = color ??
        (clamped >= 0.999 ? AppColors.sage : AppColors.crimson);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: clamped,
        minHeight: height,
        backgroundColor: AppColors.surfaceSubtle,
        valueColor: AlwaysStoppedAnimation<Color>(fillColor),
      ),
    );
  }
}
