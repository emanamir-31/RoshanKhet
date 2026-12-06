import 'package:flutter/material.dart';
import '../Constants/AppColors.dart';
import '../Localization/app_language.dart';
import 'AppButton.dart';

class AppErrorState extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const AppErrorState({super.key, this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final text = message ?? context.l10n('Something went wrong.', 'کچھ غلط ہو گیا۔');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: AppColors.error),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              AppButton(label: context.l10n('Retry', 'دوبارہ کوشش کریں'), onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}