import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/prototype_widgets.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenHeader(
      title: 'Admin Control Panel',
      avatarAsset: 'assets/images/admin-avatar.jpg',
      leading: const BackButton(),
      actions: [
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications_outlined),
        ),
        const Padding(
          padding: EdgeInsets.only(right: 12),
          child: CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primaryLight,
            child: Icon(Icons.person, size: 20, color: AppColors.primary),
          ),
        ),
      ],
    ),
    body: LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Agricultural Marketplace',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const Text(
            'System overview and pending approvals',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          GridView.count(
            crossAxisCount: constraints.maxWidth >= 700 ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: constraints.maxWidth >= 700 ? 1.28 : .9,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              _StatCard(
                'Active Farmers',
                '12,480',
                '+8.2%',
                Icons.groups_outlined,
                AppColors.primary,
              ),
              _StatCard(
                'Market Listings',
                '3,284',
                '+3.1%',
                Icons.storefront_outlined,
                AppColors.accentDark,
              ),
              _StatCard(
                'Pending Reviews',
                '18',
                'Needs action',
                Icons.fact_check_outlined,
                AppColors.error,
              ),
              _StatCard(
                'Monthly Volume',
                'PKR 8.4M',
                '+12.5%',
                Icons.trending_up,
                AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionTitle('Pending Approvals'),
          const SizedBox(height: 12),
          ...const [
            ('Green Valley Farm', 'Seller verification', 'Lahore'),
            ('Ahmed Agro Store', 'Product listing', 'Multan'),
            ('Punjab Seeds Ltd.', 'Vendor registration', 'Faisalabad'),
          ].map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TonalCard(
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.surfaceHigh,
                      child: Icon(
                        Icons.business_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${item.$2} • ${item.$3}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (choice) =>
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$choice: ${item.$1}')),
                          ),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'Approved',
                          child: Text('Approve'),
                        ),
                        PopupMenuItem(value: 'Rejected', child: Text('Reject')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const SectionTitle('Regional Yield Health'),
          const SizedBox(height: 12),
          TonalCard(
            color: AppColors.primaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Punjab Crop Heat Map',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mock regional health distribution',
                  style: TextStyle(color: AppColors.primaryLight),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _HeatCell('Lahore', .92),
                    _HeatCell('Multan', .78),
                    _HeatCell('Faisalabad', .86),
                    _HeatCell('Bahawalpur', .63),
                    _HeatCell('Rawalpindi', .81),
                    _HeatCell('Sialkot', .89),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value, this.trend, this.icon, this.color);
  final String label;
  final String value;
  final String trend;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => TonalCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: color),
        Text(
          value,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Text(
          trend,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _HeatCell extends StatelessWidget {
  const _HeatCell(this.city, this.health);
  final String city;
  final double health;
  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    height: 70,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Color.lerp(
        const Color(0xFFFFD87C),
        AppColors.primaryFixedDim,
        health,
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          city,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const Spacer(),
        Text(
          '${(health * 100).round()}% healthy',
          style: const TextStyle(fontSize: 9, color: AppColors.primary),
        ),
      ],
    ),
  );
}
