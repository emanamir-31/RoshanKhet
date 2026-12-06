import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppStatusChip.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/OrderService.dart';
import 'OrderDetailScreen.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await OrderService().getOrders();
      if (!mounted) return;
      setState(() { _orders = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = InputValidators.apiError(e); _isLoading = false; });
    }
  }

  ChipType _typeFor(String status) {
    switch (status) {
      case 'PLACED': return ChipType.warning;
      case 'CONFIRMED': return ChipType.neutral;
      case 'DISPATCHED': return ChipType.neutral;
      case 'DELIVERED': return ChipType.success;
      case 'CANCELLED': return ChipType.error;
      default: return ChipType.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = context.isUrdu;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('My Orders', 'میرے آرڈرز')),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Center(child: LanguageToggleButton(compact: true)),
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _orders.isEmpty
          ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: context.l10n('No orders yet', 'ابھی کوئی آرڈر نہیں ہے'),
            )
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _orders.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final order = _orders[i];
            final status = order['status'] ?? '';
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
                );
                _load();
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('#${(order['public_id'] ?? '').toString().substring(0, 8)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(
                            context.l10n(
                              'Qty: ${order['quantity']} · PKR ${order['unit_price']}/unit',
                              'مقدار: ${order['quantity']} · ${context.money(order['unit_price'])}/اکائی',
                            ),
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Text(context.money(order['total_amount']),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    AppStatusChip(
                      label: AppStrings.orderStatus(status, isUrdu: isUrdu),
                      type: _typeFor(status),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}