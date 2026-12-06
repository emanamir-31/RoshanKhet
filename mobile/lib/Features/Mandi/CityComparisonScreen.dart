import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Widgets/AppCard.dart';

class CityComparisonScreen extends StatelessWidget {
  const CityComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rates = const [
      {'city': 'Faisalabad', 'cityUr': 'فیصل آباد', 'price': 3900},
      {'city': 'Islamabad', 'cityUr': 'اسلام آباد', 'price': 3950},
      {'city': 'Rawalpindi', 'cityUr': 'راولپنڈی', 'price': 4020},
      {'city': 'Lahore', 'cityUr': 'لاہور', 'price': 3880},
    ]..sort((a, b) => (a['price'] as int).compareTo(b['price'] as int));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Compare Cities', 'شہروں کا موازنہ')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n('Wheat Rates', 'گندم کے نرخ'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: rates.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final isBest = i == 0;
                  final r = rates[i];
                  return AppCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            if (isBest)
                              const Padding(
                                padding: EdgeInsetsDirectional.only(end: 8),
                                child: Icon(Icons.star, color: AppColors.accent, size: 18),
                              ),
                            Text(
                              context.l10n(r['city'] as String, r['cityUr'] as String),
                              style: TextStyle(fontWeight: isBest ? FontWeight.bold : FontWeight.w500),
                            ),
                          ],
                        ),
                        Text(
                          context.money(r['price']),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isBest ? AppColors.success : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}