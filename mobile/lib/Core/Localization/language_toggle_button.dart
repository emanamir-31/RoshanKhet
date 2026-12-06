import 'package:flutter/material.dart';
import '../Constants/AppColors.dart';
import 'app_language.dart';

/// Compact EN / اردو toggle pill usable in app bars and auth/onboarding headers.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLanguageController.instance,
      builder: (context, _) {
        final controller = AppLanguageController.instance;
        final isUrdu = controller.isUrdu;
        return Tooltip(
          message: isUrdu ? 'Switch to English' : 'اردو میں تبدیل کریں',
          child: Material(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const Key('language-toggle-button'),
              onTap: controller.toggle,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 4 : 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.translate,
                      size: compact ? 14 : 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    _Segment(label: 'EN', active: !isUrdu),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        '|',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.outline,
                        ),
                      ),
                    ),
                    _Segment(label: 'اردو', active: isUrdu),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: active
          ? BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            )
          : null,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? Colors.white : AppColors.textSecondary,
        ),
      ),
    );
  }
}
