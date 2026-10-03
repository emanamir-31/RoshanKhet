import '../Orders/OrderDetailScreen.dart';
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
              Text(success ? 'Order Placed Successfully' : 'Payment Could Not Be Completed',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              Text(
                success
                    ? '${paidOnline ? 'Payment completed. ' : 'Cash on delivery selected. '}'
                        'Order ID: ${orderId ?? 'Unavailable'}'
                    : 'Please retry payment or change your payment method.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              AppButton(
                label: 'View Order',
                onPressed: orderId == null ? null : () async {
                  try {
                    final order = await OrderService().getOrderDetail(orderId!);
                    if (!context.mounted) return;
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)));
                  } catch (_) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load order. Please retry.')));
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
