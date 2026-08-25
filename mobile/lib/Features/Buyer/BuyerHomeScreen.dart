import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import 'ListingDetailScreen.dart';

class BuyerHomeScreen extends StatelessWidget {
  const BuyerHomeScreen({super.key});

  final _mockProducts = const [
    {'name': 'Fresh Wheat', 'price': 'PKR 3,950 / 40kg', 'seller': 'Ahmed Khan', 'location': 'Islamabad'},
    {'name': 'Hybrid Corn Seeds', 'price': 'PKR 2,900 / kg', 'seller': 'Bilal Traders', 'location': 'Multan'},
    {'name': 'DAP Fertilizer', 'price': 'PKR 12,300 / bag', 'seller': 'Green AgroCorp', 'location': 'Faisalabad'},
    {'name': 'Basmati Rice', 'price': 'PKR 5,200 / 40kg', 'seller': 'Noor Farms', 'location': 'Lahore'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Featured Products', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _mockProducts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.78,
              ),
              itemBuilder: (context, i) {
                final p = _mockProducts[i];
                return GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ListingDetailScreen(product: p)),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            child: const Center(child: Icon(Icons.grass, color: AppColors.primary, size: 32)),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p['name']!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(p['price']!,
                                  style: const TextStyle(fontSize: 12, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}