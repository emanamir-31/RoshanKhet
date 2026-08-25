import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppStatusChip.dart';
import 'OrderDetailScreen.dart';

class OrderListScreen extends StatelessWidget {
  const OrderListScreen({super.key});

  final _mockOrders = const [
    {'id': '#RK-20394', 'item': 'Fresh Wheat (200kg)', 'status': 'Placed', 'total': 'PKR 790,000'},
    {'id': '#RK-20387', 'item': 'DAP Fertilizer (30 bags)', 'status': 'Dispatched', 'total': 'PKR 369,000'},
    {'id': '#RK-20351', 'item': 'Hybrid Corn Seeds (50kg)', 'status': 'Delivered', 'total': 'PKR 145,000'},
    {'id': '#RK-20302', 'item': 'Basmati Rice (100kg)', 'status': 'Cancelled', 'total': 'PKR 130,000'},
  ];

  ChipType _typeFor(String status) {
    switch (status) {
      case 'Placed': return ChipType.warning;
      case 'Dispatched': return ChipType.neutral;
      case 'Delivered': return ChipType.success;
      case 'Cancelled': return ChipType.error;
      default: return ChipType.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('My Orders')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _mockOrders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final order = _mockOrders[i];
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
            ),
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
                        Text(order['id']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(order['item']!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(order['total']!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  AppStatusChip(label: order['status']!, type: _typeFor(order['status']!)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}