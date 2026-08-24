import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import 'ListingStatusScreen.dart';

class ListingPreviewScreen extends StatelessWidget {
  final String name;
  final String price;
  final String city;
  final String description;

  const ListingPreviewScreen({
    super.key,
    required this.name,
    required this.price,
    required this.city,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Preview')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.image, size: 48, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(name.isEmpty ? 'Product Name' : name,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(price, style: const TextStyle(fontSize: 16, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                  Text(' $city', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 16),
              Text(description.isEmpty ? 'No description added.' : description,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
              const Spacer(),
              AppButton(
                label: 'Submit for Approval',
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const ListingStatusScreen(status: ListingStatus.pending),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}