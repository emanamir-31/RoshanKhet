import 'package:flutter/material.dart';
import '../Constants/AppColors.dart';

enum ChipType { success, warning, error, neutral }

class AppStatusChip extends StatelessWidget {
  final String label;
  final ChipType type;

  const AppStatusChip({
    super.key,
    required this.label,
    this.type = ChipType.neutral,
  });

  Color get _bgColor {
    switch (type) {
      case ChipType.success:
        return AppColors.success.withValues(alpha: 0.12);
      case ChipType.warning:
        return AppColors.warning.withValues(alpha: 0.12);
      case ChipType.error:
        return AppColors.error.withValues(alpha: 0.12);
      case ChipType.neutral:
        return AppColors.chipBackground;
    }
  }

  Color get _textColor {
    switch (type) {
      case ChipType.success:
        return AppColors.success;
      case ChipType.warning:
        return AppColors.warning;
      case ChipType.error:
        return AppColors.error;
      case ChipType.neutral:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
