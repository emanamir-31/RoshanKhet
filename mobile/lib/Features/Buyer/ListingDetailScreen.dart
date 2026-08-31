import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import 'CartStore.dart';

class ListingDetailScreen extends StatelessWidget {
  final Map<String, dynamic> product;
  const ListingDetailScreen({super.key, required this.product});

  // Dynamic Map ko Map<String, String> mein convert karne ke liye helper method
  Map<String, String> _toStringMap(Map<String, dynamic> map) {
    return map.map((key, value) => MapEntry(key, value?.toString() ?? ''));
  }

  @override
  Widget build(BuildContext context) {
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
                'PKR ${product['price']} / ${product['quantity_unit'] ?? ''}',
                style: const TextStyle(
                  fontSize: 18,
                  color: AppColors.accentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${product['quantity']} ${product['quantity_unit'] ?? ''} available',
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
              const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 6),
              Text(
                product['description'] ?? '',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 28),
              AppButton(
                label: 'Add to Cart',
                onPressed: () {
                  CartStore.instance.add(_toStringMap(product)); // Dynamic Map convert kar ke bhej rahe hain
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to cart')),
                  );
                },
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Buy Now',
                isOutlined: true,
                onPressed: () {
                  CartStore.instance.add(_toStringMap(product)); // Dynamic Map convert kar ke bhej rahe hain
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