import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import 'package:flutter/material.dart';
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
  bool _checkingPaymentMethods = false;
  final Set<String> _availableOnlineMethods = {};
  bool get _paymentReady =>
      _paymentMethod == 'cod' ||
      (!_checkingPaymentMethods &&
          _availableOnlineMethods.contains(_paymentMethod));
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  num _toNum(dynamic v) => num.tryParse(v?.toString() ?? '') ?? 0;

  Future<void> _selectPaymentMethod(String method) async {
    setState(() {
      _paymentMethod = method;
      _checkingPaymentMethods = method != 'cod';
    });
    if (method == 'cod') return;
    try {
      final methods = await PaymentService().getMethods();
      if (!mounted) return;
      setState(() {
        _availableOnlineMethods
          ..clear()
          ..addAll(
            methods
                .where((item) => item['available'] == true)
                .map((item) => item['id'].toString()),
          );
      });
    } catch (_) {
      if (!mounted) return;
      setState(_availableOnlineMethods.clear);
    } finally {
      if (mounted) setState(() => _checkingPaymentMethods = false);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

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
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Checkout', 'چیک آؤٹ')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n('Delivery Address', 'ترسیل کا پتہ'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _addressController,
                  maxLength: 1000,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: context.l10n(
                      'House, street, city',
                      'مکان، گلی، شہر',
                    ),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 1000),
                ),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Contact Phone', 'رابطہ فون نمبر'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  maxLength: 20,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: '+92 3XX XXXXXXX',
                  ),
                  validator: InputValidators.phone,
                ),
                const SizedBox(height: 20),

                Text(
                  context.l10n('Order Items', 'آرڈر کی اشیاء'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ...items.map(
                  (i) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${i.product['title']} x${i.quantity}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          context.money(
                            _toNum(i.product['price']) * i.quantity,
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 24),
                _summaryRow(
                  context.l10n('Subtotal', 'ذیلی کل'),
                  context.money(subtotal),
                ),
                _summaryRow(
                  context.l10n('Delivery Fee', 'ڈیلیوری فیس'),
                  context.money(deliveryFee),
                ),
                const Divider(height: 24),
                _summaryRow(
                  context.l10n('Total', 'کل رقم'),
                  context.money(total),
                  bold: true,
                ),
                const SizedBox(height: 20),

                Text(
                  context.l10n('Payment Method', 'ادائیگی کا طریقہ'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                _paymentOption(
                  'cod',
                  context.l10n('Cash on Delivery', 'ترسیل پر نقد ادائیگی'),
                  Icons.money,
                ),
                _paymentOption(
                  'easypaisa',
                  context.l10n('Easypaisa', 'ایزی پیسہ'),
                  Icons.account_balance_wallet_outlined,
                ),
                _paymentOption(
                  'payfast',
                  context.l10n(
                    'Bank Transfer (PayFast)',
                    'بینک ٹرانسفر (PayFast)',
                  ),
                  Icons.account_balance_outlined,
                ),
                if (_paymentMethod != 'cod')
                  Text(
                    _checkingPaymentMethods
                        ? context.l10n(
                            'Checking payment availability...',
                            'ادائیگی کی دستیابی چیک کی جا رہی ہے...',
                          )
                        : !_paymentReady
                        ? context.l10n(
                            'Sandbox payments are not available yet. Please choose Cash on Delivery.',
                            'سینڈ باکس ادائیگیاں ابھی دستیاب نہیں ہیں۔ براہ کرم ترسیل پر نقد ادائیگی منتخب کریں۔',
                          )
                        : context.l10n(
                            'Sandbox test payment. No real money will be transferred.',
                            'سینڈ باکس ٹیسٹ ادائیگی۔ اصل رقم منتقل نہیں ہوگی۔',
                          ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 28),

                AppButton(
                  label: context.l10n('Place Order', 'آرڈر دیں'),
                  isLoading: _isProcessing,
                  onPressed: items.isEmpty || !_paymentReady
                      ? null
                      : _handlePlaceOrder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handlePlaceOrder() async {
    if (_isProcessing || !_paymentReady || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isProcessing = true);
    final items = List<CartItem>.of(CartStore.instance.items);
    if (items.isEmpty) {
      setState(() => _isProcessing = false);
      return;
    }
    if (items.any(
      (item) =>
          item.quantity <= 0 ||
          item.quantity > 1000000 ||
          _toNum(item.product['price']) <= 0 ||
          item.product['public_id'] == null,
    )) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n(
              'Your cart contains an invalid item. Remove it and try again.',
              'آپ کی ٹوکری میں ایک غلط شے موجود ہے۔ اسے ہٹا کر دوبارہ کوشش کریں۔',
            ),
          ),
        ),
      );
      return;
    }
    final paymentMethod = _paymentMethod;

    try {
      String? lastOrderId;
      for (final item in items) {
        final order = await OrderService().createOrder(
          listingId: item.product['public_id'],
          quantity: item.quantity.toString(),
          deliveryAddress: _addressController.text.trim(),
          contactPhone: InputValidators.normalizePakistaniMobile(
            _phoneController.text,
          )!,
        );
        lastOrderId = order['public_id']?.toString();
        if (lastOrderId == null) {
          throw StateError('Missing order identifier');
        }
        CartStore.instance.remove(item);
        if (paymentMethod != 'cod') {
          final payment = await PaymentService().initiatePayment(
            lastOrderId,
            paymentMethod: paymentMethod,
          );
          final transaction = payment['transaction'];
          final metadata = transaction is Map
              ? transaction['provider_metadata']
              : null;
          if (transaction is! Map ||
              transaction['status'] != 'SUCCESS' ||
              transaction['provider'] != paymentMethod ||
              (metadata is Map && metadata['mock'] == true)) {
            throw StateError(
              'Order created, but payment is not complete. Check My Orders before retrying.',
            );
          }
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
            paidOnline: paymentMethod != 'cod',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? context.l10n(
                    'Your order may have been created. Check My Orders before retrying.',
                    'ممکن ہے آپ کا آرڈر بن گیا ہو۔ دوبارہ کوشش سے پہلے میرے آرڈرز چیک کریں۔',
                  )
                : InputValidators.apiError(e),
          ),
        ),
      );
    }
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentOption(String value, String label, IconData icon) {
    final selected = _paymentMethod == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: _isProcessing ? null : () => _selectPaymentMethod(value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surface,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.primary : AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
