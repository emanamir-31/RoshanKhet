import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Widgets/AppButton.dart';
import 'CartStore.dart';

class ListingDetailScreen extends StatelessWidget {
  final Map<String, dynamic> product;
  const ListingDetailScreen({super.key, required this.product});

  Map<String, String> _toStringMap(Map<String, dynamic> map) {
    return map.map((key, value) => MapEntry(key, value?.toString() ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    final unit = context.unitLabel(product['quantity_unit']);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(product['title'] ?? ''),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(
                  child: Icon(Icons.grass, size: 56, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                product['title'] ?? '',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '${context.money(product['price'])} / $unit',
                style: const TextStyle(
                  fontSize: 18,
                  color: AppColors.accentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n(
                  '${product['quantity']} ${product['quantity_unit'] ?? ''} available',
                  '${product['quantity']} $unit دستیاب',
                ),
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                  Text(
                    ' ${product['city'] ?? ''}, ${product['district'] ?? ''}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n('Description', 'تفصیل'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                product['description'] ?? '',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 28),
              AppButton(
                label: context.l10n('Add to Cart', 'ٹوکری میں شامل کریں'),
                onPressed: () {
                  CartStore.instance.add(_toStringMap(product));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.l10n('Added to cart', 'ٹوکری میں شامل کر دیا گیا')),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              AppButton(
                label: context.l10n('Buy Now', 'ابھی خریدیں'),
                isOutlined: true,
                onPressed: () {
                  CartStore.instance.add(_toStringMap(product));
                  Navigator.of(context).pushNamed('/checkout');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}