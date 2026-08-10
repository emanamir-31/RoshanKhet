import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/prototype_widgets.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  String _payment = 'JazzCash';
  bool _placingOrder = false;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  void _placeOrder() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _placingOrder = true);
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _placingOrder = false);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            size: 52,
            color: AppColors.success,
          ),
          title: const Text('Order confirmed'),
          content: const Text(
            'Your prototype order has been placed successfully.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const ScreenHeader(title: 'Secure Checkout', leading: BackButton()),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Order Summary'),
          const SizedBox(height: 12),
          TonalCard(
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/checkout-dap.jpg',
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAP Fertilizer',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '50 kg • Quantity 1',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  'PKR 12,450',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Shipping Address'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'House, village, city and province',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Shipping address is required'
                : null,
          ),
          const SizedBox(height: 24),
          const SectionTitle('Payment Method'),
          const SizedBox(height: 12),
          ...['JazzCash', 'EasyPaisa', 'Bank Transfer'].map(
            (method) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TonalCard(
                padding: EdgeInsets.zero,
                child: RadioListTile<String>(
                  value: method,
                  groupValue: _payment,
                  onChanged: (value) => setState(() => _payment = value!),
                  title: Text(method),
                  secondary: Icon(
                    method == 'Bank Transfer'
                        ? Icons.account_balance_outlined
                        : Icons.account_balance_wallet_outlined,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const TonalCard(
            color: AppColors.surfaceLow,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Text('Subtotal'), Text('PKR 12,450')],
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Text('Delivery'), Text('PKR 250')],
                ),
                Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'PKR 12,700',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const PrototypeNotice(
            message: 'Your payment information is encrypted and protected.',
            icon: Icons.verified_user_outlined,
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Place Order',
            onPressed: _placeOrder,
            isLoading: _placingOrder,
            trailingIcon: Icons.lock_outline,
          ),
        ],
      ),
    ),
  );
}
