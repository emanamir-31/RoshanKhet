import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/prototype_widgets.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final List<_StockItem> _items = [
    const _StockItem('Urea Fertilizer', 24, 40, Icons.compost_outlined),
    const _StockItem('DAP Fertilizer', 8, 30, Icons.science_outlined),
    const _StockItem('Wheat Seeds', 42, 60, Icons.grass),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenHeader(
      title: 'Inventory',
      avatarAsset: 'assets/images/inventory-avatar.jpg',
      leading: const BackButton(),
      actions: [
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications_outlined),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: _addItem,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        const Text(
          'Inventory Dashboard',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const Text(
          'Monitor stock and warehouse capacity',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        const PrototypeNotice(
          message:
              'Low stock: DAP Fertilizer has fallen below the recommended level.',
          icon: Icons.warning_amber,
        ),
        const SizedBox(height: 24),
        const SectionTitle('Stock Levels'),
        const SizedBox(height: 12),
        ..._items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TonalCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(item.icon, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${item.current} of ${item.capacity} bags',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${(item.current / item.capacity * 100).round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: item.current / item.capacity,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(10),
                    color: item.current / item.capacity < .35
                        ? AppColors.error
                        : AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const SectionTitle('Storage Capacity'),
        const SizedBox(height: 12),
        const TonalCard(
          color: AppColors.primaryContainer,
          child: Column(
            children: [
              _Capacity(
                label: 'Cold Storage',
                value: .65,
                color: AppColors.primaryFixedDim,
              ),
              SizedBox(height: 18),
              _Capacity(
                label: 'Dry Silos',
                value: .92,
                color: AppColors.accent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Recent Alerts'),
        const SizedBox(height: 12),
        const TonalCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.water_drop_outlined,
                  color: AppColors.accentDark,
                ),
                title: Text('Warehouse Humidity Spike'),
                subtitle: Text('Silo #02 reached 16% humidity • 2 hours ago'),
              ),
              Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                ),
                title: Text('Order Delivered'),
                subtitle: Text('500 kg wheat seeds • 5 hours ago'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Image.asset(
                'assets/images/inventory-warehouse.jpg',
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC012D1D)],
                  ),
                ),
                child: const Text(
                  'Learn how to extend grain shelf life by 20%',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  void _addItem() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add stock item'),
        content: const TextField(
          decoration: InputDecoration(hintText: 'Item name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(content: Text('Stock item added locally')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _StockItem {
  const _StockItem(this.name, this.current, this.capacity, this.icon);
  final String name;
  final int current;
  final int capacity;
  final IconData icon;
}

class _Capacity extends StatelessWidget {
  const _Capacity({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white)),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: value,
        color: color,
        backgroundColor: const Color(0x3386AF99),
        minHeight: 7,
        borderRadius: BorderRadius.circular(10),
      ),
    ],
  );
}
