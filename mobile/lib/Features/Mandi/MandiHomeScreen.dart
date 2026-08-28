import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import 'CityComparisonScreen.dart';
import 'PriceAlertSheet.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class MandiHomeScreen extends StatefulWidget {
  const MandiHomeScreen({super.key});

  @override
  State<MandiHomeScreen> createState() => _MandiHomeScreenState();
}

class _MandiHomeScreenState extends State<MandiHomeScreen> {
  String _selectedCrop = 'Wheat';
  bool _isLoading = false;
  bool _hasError = false;
  final _crops = const ['Wheat', 'Cotton', 'Rice', 'Sugarcane', 'Maize'];

  final _mockRates = const [
    {'city': 'Islamabad', 'min': 3900, 'max': 3980, 'avg': 3950, 'trend': 'up', 'updated': '2h ago'},
    {'city': 'Rawalpindi', 'min': 3980, 'max': 4060, 'avg': 4020, 'trend': 'up', 'updated': '1h ago'},
    {'city': 'Lahore', 'min': 3830, 'max': 3920, 'avg': 3880, 'trend': 'down', 'updated': '3h ago'},
    {'city': 'Faisalabad', 'min': 3860, 'max': 3940, 'avg': 3900, 'trend': 'up', 'updated': 'yesterday'},
    {'city': 'Multan', 'min': 3800, 'max': 3870, 'avg': 3835, 'trend': 'down', 'updated': '5h ago'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Mandi Rates'),
        actions: [
          IconButton(
            icon: const Icon(Icons.compare_arrows),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CityComparisonScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search crop or city',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _crops.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final crop = _crops[i];
                  final selected = crop == _selectedCrop;
                  return ChoiceChip(
                    label: Text(crop),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCrop = crop),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textPrimary, fontSize: 12),
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Last updated: 2 hours ago', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const AppLoader()
                  : _hasError
                  ? AppErrorState(
                message: 'Unable to load mandi rates.',
                onRetry: () {
                  setState(() {
                    _hasError = false;
                    _isLoading = false;
                  });
                },
              )
                  : _mockRates.isEmpty
                  ? const AppEmptyState(
                icon: Icons.bar_chart_outlined,
                title: 'No mandi rates available',
                message: 'There are no rates available for this crop right now.',
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: _mockRates.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _PriceCard(
                  data: _mockRates[i],
                  crop: _selectedCrop,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const PriceAlertSheet(),
          );
        },
        icon: const Icon(Icons.notifications_active_outlined, color: Colors.white),
        label: const Text('Price Alert', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _PriceCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final String crop;
  const _PriceCard({required this.data, required this.crop});

  @override
  State<_PriceCard> createState() => _PriceCardState();
}

class _PriceCardState extends State<_PriceCard> {
  bool _following = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final isUp = d['trend'] == 'up';
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${widget.crop} — ${d['city']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Min: PKR ${d['min']}  ·  Max: PKR ${d['max']}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text('Updated ${d['updated']}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Text('PKR ${d['avg']}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                  const SizedBox(width: 4),
                  Icon(isUp ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14, color: isUp ? AppColors.success : AppColors.error),
                ],
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () => setState(() => _following = !_following),
                child: Text(
                  _following ? 'Following' : 'Follow',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _following ? AppColors.success : AppColors.accentDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}