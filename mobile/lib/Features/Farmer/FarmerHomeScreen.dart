import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../core/widgets/AppStatusChip.dart';
import '../Orders/OrdersListScreen.dart';
import '../Mandi/MandiHomeScreen.dart';
import '../Marketplace/MyListingsScreen.dart';
import '../Inventory/InventoryScreen.dart';

class FarmerHomeScreen extends StatelessWidget {
  const FarmerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(),
            const SizedBox(height: 8),
            _buildOfflineBanner(),
            const SizedBox(height: 16),
            _buildScanCard(),
            const SizedBox(height: 20),
            const Text('Quick Actions',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            _buildQuickActions(context),
            const SizedBox(height: 24),
            _sectionHeader("Today's Mandi Rates", 'View All'),
            const SizedBox(height: 10),
            _buildMandiRow('Wheat — Islamabad', 'PKR 3,950 / 40kg', true),
            const SizedBox(height: 8),
            _buildMandiRow('Wheat — Rawalpindi', 'PKR 4,020 / 40kg', true),
            const SizedBox(height: 24),
            _sectionHeader('Recent Diagnosis', ''),
            const SizedBox(height: 10),
            _buildDiagnosisCard(),
            const SizedBox(height: 24),
            _sectionHeader('Order Summary', ''),
            const SizedBox(height: 10),
            _buildOrderSummary(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primaryLight,
          child: Icon(Icons.person, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Good morning, Abdullah',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                  SizedBox(width: 2),
                  Text('Islamabad, Pakistan',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
        Stack(
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: const [
          Icon(Icons.wifi_off, size: 16, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
            child: Text('You are offline. Showing last saved data.',
                style: TextStyle(fontSize: 12, color: AppColors.warning)),
          ),
        ],
      ),
    );
  }

  Widget _buildScanCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Scan Wheat Plant',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Detect possible wheat disease',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Start Scan', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      ('Mandi Rates', Icons.trending_up, () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MandiHomeScreen()),
      )),
      ('My Listings', Icons.list_alt, () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MyListingsScreen()),
      )),
      ('Inventory', Icons.inventory_2_outlined, () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const InventoryScreen()),
      )),
      ('My Orders', Icons.receipt_long_outlined, () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const OrderListScreen()),
      )),
    ];

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.75,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: actions.map<Widget>((a) {
        return GestureDetector(
          onTap: a.$3,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(a.$2, color: AppColors.primary, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                a.$1,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.textPrimary),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _sectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        if (action.isNotEmpty)
          Text(action, style: const TextStyle(fontSize: 12, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildMandiRow(String title, String price, bool up) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Row(
            children: [
              Text(price, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              Icon(up ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 14, color: up ? AppColors.success : AppColors.error),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard() {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.eco_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Leaf Rust', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 2),
                Text('Confidence: 91% · Checked today',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const AppStatusChip(label: 'Moderate', type: ChipType.warning),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Row(
      children: [
        Expanded(
          child: AppCard(
            child: Column(
              children: const [
                Text('1', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.warning)),
                SizedBox(height: 2),
                Text('Pending Order', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppCard(
            child: Column(
              children: const [
                Text('2', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.success)),
                SizedBox(height: 2),
                Text('Completed Orders', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}