import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';

enum ListingStatus { pending, approved, rejected }

class ListingStatusScreen extends StatelessWidget {
  final ListingStatus status;
  final String? rejectionReason;

  const ListingStatusScreen({super.key, required this.status, this.rejectionReason});

  @override
  Widget build(BuildContext context) {
    late IconData icon;
    late Color color;
    late String title;
    late String message;

    switch (status) {
      case ListingStatus.pending:
        icon = Icons.hourglass_top;
        color = AppColors.warning;
        title = 'Pending Approval';
        message = 'Your listing has been submitted and is awaiting admin review. This usually takes less than 24 hours.';
        break;
      case ListingStatus.approved:
        icon = Icons.check_circle;
        color = AppColors.success;
        title = 'Listing Approved';
        message = 'Your listing is now live on the marketplace and visible to buyers.';
        break;
      case ListingStatus.rejected:
        icon = Icons.cancel;
        color = AppColors.error;
        title = 'Listing Rejected';
        message = rejectionReason ?? 'Your listing did not meet marketplace guidelines. Please edit and resubmit.';
        break;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90, height: 90,
                decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                child: Icon(icon, size: 44, color: color),
              ),
              const SizedBox(height: 24),
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 32),
              AppButton(
                label: status == ListingStatus.rejected ? 'Edit & Resubmit' : 'Back to Marketplace',
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}