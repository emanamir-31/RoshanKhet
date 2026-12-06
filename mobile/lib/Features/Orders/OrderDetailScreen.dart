import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/OrderService.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static const _stages = ['PLACED', 'CONFIRMED', 'DISPATCHED', 'DELIVERED'];
  bool _isCancelling = false;

  Future<void> _cancel() async {
    if (_isCancelling) return;
    setState(() => _isCancelling = true);
    try {
      await OrderService().cancelOrder(widget.order['public_id']);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCancelling = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(InputValidators.apiError(e))));
    }
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n('Cancel Order?', 'آرڈر منسوخ کریں؟')),
        content: Text(
          context.l10n(
            'Are you sure you want to cancel this order? This cannot be undone.',
            'کیا آپ واقعی یہ آرڈر منسوخ کرنا چاہتے ہیں؟ یہ عمل واپس نہیں ہو سکتا۔',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n('No', 'نہیں')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cancel();
            },
            child: Text(
              context.l10n('Yes, Cancel', 'جی ہاں، منسوخ کریں'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.order['status'] ?? '';
    final isCancelled = status == 'CANCELLED';
    final currentStage = _stages.indexOf(status);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('#${widget.order['public_id'].toString().substring(0, 8)}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n(
                  'Quantity: ${widget.order['quantity']}',
                  'مقدار: ${widget.order['quantity']}',
                ),
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                context.money(widget.order['total_amount']),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.accentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n(
                  'Delivery: ${widget.order['delivery_address'] ?? ''}',
                  'ترسیل: ${widget.order['delivery_address'] ?? ''}',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),

              if (isCancelled)
                Text(
                  context.l10n('This order was cancelled.', 'یہ آرڈر منسوخ کر دیا گیا تھا۔'),
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Column(
                  children: List.generate(_stages.length, (i) {
                    final done = i <= currentStage;
                    final stageText = context.isUrdu
                        ? AppStrings.orderStatus(_stages[i], isUrdu: true)
                        : _stages[i][0] + _stages[i].substring(1).toLowerCase();
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: done
                                    ? AppColors.primary
                                    : AppColors.border,
                                shape: BoxShape.circle,
                              ),
                              child: done
                                  ? const Icon(
                                      Icons.check,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            if (i != _stages.length - 1)
                              Container(
                                width: 2,
                                height: 40,
                                color: done
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            stageText,
                            style: TextStyle(
                              fontWeight: done
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: done
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              const SizedBox(height: 28),

              if (status == 'PLACED')
                AppButton(
                  label: context.l10n('Cancel Order', 'آرڈر منسوخ کریں'),
                  isOutlined: true,
                  isLoading: _isCancelling,
                  onPressed: _showCancelDialog,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
