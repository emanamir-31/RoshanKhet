import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../core/widgets/AppCard.dart';
import 'AddInventoryScreen.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  bool _isLoading = false;
  bool _hasError = false;

  final _mockItems = const [
    {'name': 'Wheat Seeds', 'category': 'Seeds', 'qty': '340 kg', 'low': false},
    {
      'name': 'DAP Fertilizer',
      'category': 'Fertilizers',
      'qty': '12 bags',
      'low': true,
    },
    {
      'name': 'Harvested Wheat',
      'category': 'Harvested Wheat',
      'qty': '1,200 kg',
      'low': false,
    },
    {
      'name': 'Pesticide Spray',
      'category': 'Other Supplies',
      'qty': '3 bottles',
      'low': true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final lowStockCount = _mockItems.where((i) => i['low'] == true).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Inventory'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const AppLoader()
            : _hasError
            ? AppErrorState(
                message: 'Unable to load inventory.',
                onRetry: () {
                  setState(() {
                    _hasError = false;
                    _isLoading = false;
                  });
                },
              )
            : _mockItems.isEmpty
            ? const AppEmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No inventory items',
                message: 'Your inventory is currently empty.',
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          '${_mockItems.length}',
                          'Total Items',
                          AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          '$lowStockCount',
                          'Low Stock',
                          AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'All Items',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ..._mockItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'] as String,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    item['category'] as String,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  item['qty'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                if (item['low'] == true)
                                  const Text(
                                    'Low Stock',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.error,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const AddInventoryScreen())),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _statCard(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
