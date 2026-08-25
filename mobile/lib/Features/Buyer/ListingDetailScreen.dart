import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import 'CartStore.dart';
import '../../Core/Routing/RouteNames.dart';

class ListingDetailScreen extends StatelessWidget {
  final Map<String, String> product;
  const ListingDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: Text(product['name']!)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 200,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(18)),
                child: const Center(child: Icon(Icons.grass, size: 56, color: AppColors.primary)),
              ),
              const SizedBox(height: 20),
              Text(product['name']!, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(product['price']!, style: const TextStyle(fontSize: 18, color: AppColors.accentDark, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const CircleAvatar(radius: 16, backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.person, size: 18, color: AppColors.primary)),
                  const SizedBox(width: 8),
                  Text(product['seller']!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 10),
                  const Icon(Icons.star, size: 14, color: AppColors.accent),
                  const Text(' 4.6', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                  Text(' ${product['location']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 6),
              const Text(
                'Good quality produce, freshly harvested. Available for immediate pickup or delivery within city.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Add to Cart',
                      isOutlined: true,
                      onPressed: () {
                        CartStore.instance.add(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Added to cart')),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Buy Now',
                      onPressed: () {
                        CartStore.instance.add(product);
                        Navigator.of(context).pushNamed(RouteNames.checkout);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.flag_outlined, size: 16, color: AppColors.textSecondary),
                label: const Text('Report Listing', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}