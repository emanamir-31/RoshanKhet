import 'package:flutter/material.dart';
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
        title: const Text('Cancel Order?'),
        content: const Text(
          'Are you sure you want to cancel this order? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cancel();
            },
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: AppColors.error),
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
                'Quantity: ${widget.order['quantity']}',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                'PKR ${widget.order['total_amount']}',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.accentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Delivery: ${widget.order['delivery_address'] ?? ''}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),

              if (isCancelled)
                const Text(
                  'This order was cancelled.',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                )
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
                            _stages[i][0] +
                                _stages[i].substring(1).toLowerCase(),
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
                  label: 'Cancel Order',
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
