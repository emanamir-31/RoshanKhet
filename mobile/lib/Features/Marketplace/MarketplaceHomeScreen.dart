import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import 'MyListingsScreen.dart';
import 'CreateListingScreen.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _tabs = const ['All', 'Crops', 'Seeds', 'Fertilizers'];
  bool _isLoading = false;
  bool _hasError = false;

  final _mockListings = const [
    {'name': 'Fresh Wheat', 'price': 'PKR 3,950 / 40kg', 'qty': '200 kg available', 'location': 'Islamabad', 'seller': 'Ahmed Khan'},
    {'name': 'Hybrid Corn Seeds', 'price': 'PKR 2,900 / kg', 'qty': '50 kg available', 'location': 'Multan', 'seller': 'Bilal Traders'},
    {'name': 'DAP Fertilizer', 'price': 'PKR 12,300 / bag', 'qty': '30 bags available', 'location': 'Faisalabad', 'seller': 'Green AgroCorp'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Marketplace'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'My Listings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MyListingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: _isLoading
          ? const AppLoader()
          : _hasError
          ? AppErrorState(
        message: 'Unable to load marketplace listings.',
        onRetry: () {
          setState(() {
            _hasError = false;
            _isLoading = false;
          });
        },
      )
          : _mockListings.isEmpty
          ? const AppEmptyState(
        icon: Icons.storefront_outlined,
        title: 'No listings available',
        message: 'There are no marketplace listings available right now.',
      )
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _mockListings.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = _mockListings[i];

          return AppCard(
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.grass,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name']!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['price']!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.accentDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['qty']!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          Expanded(
                            child: Text(
                              ' ${item['location']} · ${item['seller']}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateListingScreen()),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Listing', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}