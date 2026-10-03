import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/OrderService.dart';
import '../../Core/Network/PaymentService.dart';
import 'CartStore.dart';
import 'PaymentResultScreen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _paymentMethod = 'cod';
  bool _isProcessing = false;
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  num _toNum(dynamic v) => num.tryParse(v?.toString() ?? '') ?? 0;

  @override
  Widget build(BuildContext context) {
    final items = CartStore.instance.items;
    const deliveryFee = 200;
    num subtotal = 0;
    for (final i in items) {
      subtotal += _toNum(i.product['price']) * i.quantity;
    }
    final total = subtotal + deliveryFee;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Checkout')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Delivery Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(hintText: 'House, street, city'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                const Text('Contact Phone', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '+92 3XX XXXXXXX'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 20),

                const Text('Order Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                ...items.map((i) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${i.product['title']} x${i.quantity}', style: const TextStyle(fontSize: 13)),
                      Text('PKR ${_toNum(i.product['price']) * i.quantity}', style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                )),
                const Divider(height: 24),
                _summaryRow('Subtotal', 'PKR $subtotal'),
                _summaryRow('Delivery Fee', 'PKR $deliveryFee'),
                const Divider(height: 24),
                _summaryRow('Total', 'PKR $total', bold: true),
                const SizedBox(height: 20),

                const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                _paymentOption('cod', 'Cash on Delivery', Icons.money),
                _paymentOption('wallet', 'Mobile Wallet', Icons.account_balance_wallet_outlined),
                _paymentOption('bank', 'Bank Transfer', Icons.account_balance_outlined),
                const SizedBox(height: 28),

                AppButton(
                  label: 'Place Order',
                  isLoading: _isProcessing,
                  onPressed: _handlePlaceOrder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handlePlaceOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isProcessing = true);
    final items = CartStore.instance.items;

    try {
      String? lastOrderId;
      for (final item in items) {
        final order = await OrderService().createOrder(
          listingId: item.product['public_id'],
          quantity: item.quantity.toString(),
          deliveryAddress: _addressController.text,
          contactPhone: _phoneController.text,
        );
        lastOrderId = order['public_id']?.toString();
        if (_paymentMethod != 'cod' && lastOrderId != null) {
          await PaymentService().initiatePayment(lastOrderId);
        }
      }
      if (!mounted) return;
      setState(() => _isProcessing = false);
      CartStore.instance.clear();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentResultScreen(
            success: true,
            orderId: lastOrderId,
            paidOnline: _paymentMethod != 'cod',
          ),
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order failed: ${e.response?.data ?? e.message}')),
      );
    }
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _paymentOption(String value, String label, IconData icon) {
    final selected = _paymentMethod == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => setState(() => _paymentMethod = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surface,
            border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? AppColors.primary : AppColors.textSecondary, size: 20),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (selected) const Icon(Icons.check_circle, color: AppColors.primary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
