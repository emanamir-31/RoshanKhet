import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';

class OrderDetailScreen extends StatelessWidget {
  final Map<String, String> order;
  const OrderDetailScreen({super.key, required this.order});

  static const _stages = ['Placed', 'Confirmed', 'Dispatched', 'Delivered'];

  @override
  Widget build(BuildContext context) {
    final currentStage = _stages.indexOf(order['status']!);
    final isCancelled = order['status'] == 'Cancelled';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: Text(order['id']!)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(order['item']!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(order['total']!, style: const TextStyle(fontSize: 14, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
              const SizedBox(height: 28),

              if (isCancelled)
                const Text('This order was cancelled.', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600))
              else
                Column(
                  children: List.generate(_stages.length, (i) {
                    final done = i <= currentStage;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                color: done ? AppColors.primary : AppColors.border,
                                shape: BoxShape.circle,
                              ),
                              child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                            ),
                            if (i != _stages.length - 1)
                              Container(width: 2, height: 40, color: done ? AppColors.primary : AppColors.border),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(_stages[i],
                              style: TextStyle(
                                fontWeight: done ? FontWeight.bold : FontWeight.normal,
                                color: done ? AppColors.textPrimary : AppColors.textSecondary,
                              )),
                        ),
                      ],
                    );
                  }),
                ),
              const SizedBox(height: 28),

              if (order['status'] == 'Placed')
                AppButton(
                  label: 'Cancel Order',
                  isOutlined: true,
                  onPressed: () => _showCancelDialog(context),
                ),
              if (order['status'] == 'Delivered') ...[
                const SizedBox(height: 8),
                AppButton(label: 'Rate Transaction', onPressed: () {}),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: const Text('Are you sure you want to cancel this order? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('No')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Yes, Cancel', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}