import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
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
        title = context.l10n('Pending Approval', 'منظوری زیرِ التوا ہے');
        message = context.l10n(
          'Your listing has been submitted and is awaiting admin review. This usually takes less than 24 hours.',
          'آپ کا اشتہار جمع ہو گیا ہے اور ایڈمن کے جائزے کا منتظر ہے۔ عام طور پر اس میں 24 گھنٹے سے کم وقت لگتا ہے۔',
        );
        break;
      case ListingStatus.approved:
        icon = Icons.check_circle;
        color = AppColors.success;
        title = context.l10n('Listing Approved', 'اشتہار منظور ہو گیا');
        message = context.l10n(
          'Your listing is now live on the marketplace and visible to buyers.',
          'آپ کا اشتہار اب مارکیٹ پلیس پر لائیو ہے اور خریداروں کو نظر آ رہا ہے۔',
        );
        break;
      case ListingStatus.rejected:
        icon = Icons.cancel;
        color = AppColors.error;
        title = context.l10n('Listing Rejected', 'اشتہار مسترد کر دیا گیا');
        message = rejectionReason ??
            context.l10n(
              'Your listing did not meet marketplace guidelines. Please edit and resubmit.',
              'آپ کا اشتہار مارکیٹ پلیس کے رہنما اصولوں پر پورا نہیں اترا۔ براہ کرم ترمیم کر کے دوبارہ جمع کروائیں۔',
            );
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
                label: status == ListingStatus.rejected
                    ? context.l10n('Edit & Resubmit', 'ترمیم کریں اور دوبارہ جمع کروائیں')
                    : context.l10n('Back to Marketplace', 'مارکیٹ پلیس پر واپس جائیں'),
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}