import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';

class CityComparisonScreen extends StatelessWidget {
  const CityComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rates = const [
      {'city': 'Faisalabad', 'price': 3900},
      {'city': 'Islamabad', 'price': 3950},
      {'city': 'Rawalpindi', 'price': 4020},
      {'city': 'Lahore', 'price': 3880}, // lowest — best for buyer
    ]..sort((a, b) => (a['price'] as int).compareTo(b['price'] as int));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Compare Cities')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Wheat Rates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                                padding: EdgeInsets.only(right: 8),
                                child: Icon(Icons.star, color: AppColors.accent, size: 18),
                              ),
                            Text(r['city'] as String,
                                style: TextStyle(fontWeight: isBest ? FontWeight.bold : FontWeight.w500)),
                          ],
                        ),
                        Text('PKR ${r['price']}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isBest ? AppColors.success : AppColors.textPrimary,
                            )),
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