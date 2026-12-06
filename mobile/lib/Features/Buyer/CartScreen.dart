import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import 'CartStore.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    CartStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    CartStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final items = CartStore.instance.items;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Cart', 'ٹوکری')),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Center(child: LanguageToggleButton(compact: true)),
          ),
        ],
      ),
      body: items.isEmpty
          ? AppEmptyState(
        icon: Icons.shopping_cart_outlined,
        title: context.l10n('Your cart is empty', 'آپ کی ٹوکری خالی ہے'),
        message: context.l10n('Browse the marketplace to add items.', 'اشیاء شامل کرنے کے لیے مارکیٹ پلیس دیکھیں۔'),
      )
          : SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final item = items[i];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50, height: 50,
                          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.grass, color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.product['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${context.money(item.product['price'])} / ${context.unitLabel(item.product['quantity_unit'])}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          onPressed: () => CartStore.instance.decrease(item),
                        ),
                        Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          onPressed: () => CartStore.instance.increase(item),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppButton(
                label: context.l10n('Proceed to Checkout', 'چیک آؤٹ پر جائیں'),
                onPressed: () => Navigator.of(context).pushNamed('/checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
