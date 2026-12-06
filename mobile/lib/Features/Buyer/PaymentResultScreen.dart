import '../Orders/OrderDetailScreen.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Network/OrderService.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';

class PaymentResultScreen extends StatelessWidget {
  final bool success;
  final String? orderId;
  final bool paidOnline;
  const PaymentResultScreen({
    super.key,
    required this.success,
    this.orderId,
    this.paidOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final paymentText = paidOnline
        ? context.l10n('Payment completed. ', 'ادائیگی مکمل ہو گئی۔ ')
        : context.l10n('Cash on delivery selected. ', 'ترسیل پر نقد ادائیگی منتخب کی گئی۔ ');
    final idText = orderId ?? context.l10n('Unavailable', 'دستیاب نہیں');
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
                decoration: BoxDecoration(
                  color: (success ? AppColors.success : AppColors.error).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(success ? Icons.check_circle : Icons.error_outline,
                    size: 46, color: success ? AppColors.success : AppColors.error),
              ),
              const SizedBox(height: 24),
              Text(
                success
                    ? context.l10n('Order Placed Successfully', 'آرڈر کامیابی سے دے دیا گیا')
                    : context.l10n('Payment Could Not Be Completed', 'ادائیگی مکمل نہیں ہو سکی'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                success
                    ? '$paymentText${context.l10n('Order ID: $idText', 'آرڈر آئی ڈی: $idText')}'
                    : context.l10n(
                        'Please retry payment or change your payment method.',
                        'براہ کرم ادائیگی دوبارہ کریں یا ادائیگی کا طریقہ تبدیل کریں۔',
                      ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              AppButton(
                label: context.l10n('View Order', 'آرڈر دیکھیں'),
                onPressed: orderId == null ? null : () async {
                  try {
                    final order = await OrderService().getOrderDetail(orderId!);
                    if (!context.mounted) return;
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)));
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.l10n(
                              'Could not load order. Please retry.',
                              'آرڈر لوڈ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
                            ),
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
