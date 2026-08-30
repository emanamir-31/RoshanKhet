import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Routing/RouteNames.dart';
import '../../Core/Widgets/prototype_widgets.dart';
import '../../Data/mock_data.dart';
import '../Orders/OrdersListScreen.dart';
import 'farmer_shell.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenHeader(
      title: 'Roshan Khet',
      avatarAsset: 'assets/images/farmer-avatar.jpg',
      actions: [
        IconButton(
          onPressed: () => _showNotifications(context),
          icon: const Icon(Icons.notifications_outlined),
        ),
        PopupMenuButton<String>(
          onSelected: (value) => Navigator.of(context).pushNamed(value),
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: RouteNames.inventory,
              child: Text('Inventory'),
            ),
            PopupMenuItem(
              value: RouteNames.admin,
              child: Text('Admin dashboard'),
            ),
          ],
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => FarmerShell.maybeOf(context)?.selectTab(2),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: const Icon(Icons.add),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: const DecorationImage(
              image: AssetImage('assets/images/dashboard-farm.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.bottomLeft,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xE6012D1D)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Assalam-o-Alaikum,',
                  style: TextStyle(
                    color: AppColors.primaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Ahmad Khan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Your farm's health is optimal today. Ready to manage your harvest?",
                  style: TextStyle(color: Color(0xFFB9D9C7), height: 1.4),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TonalCard(
          color: const Color(0xFFFFD87C),
          child: Row(
            children: [
              const Icon(
                Icons.wb_sunny_outlined,
                size: 44,
                color: AppColors.accentDark,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weather Update • Punjab, PK',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF795D08),
                      ),
                    ),
                    Text(
                      'Perfect conditions for wheat irrigation.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5A4400)),
                    ),
                  ],
                ),
              ),
              const Text(
                '32°C',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF795D08),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Quick Actions'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.center_focus_strong,
                title: 'Scan Crop',
                subtitle: 'Identify diseases',
                onTap: () => _switchTab(context, 2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionCard(
                icon: Icons.trending_up,
                title: 'Check Mandi',
                subtitle: 'Live crop rates',
                color: AppColors.accentDark,
                onTap: () => _switchTab(context, 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionCard(
                icon: Icons.storefront_outlined,
                title: 'Sell Wheat',
                subtitle: 'Open market',
                onTap: () => _switchTab(context, 3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionCard(
                icon: Icons.storefront_outlined,
                title: 'My Orders',
                subtitle: 'Order Summary',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OrderListScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const SectionTitle(
          'Recent Activity',
          trailing: Icon(Icons.history, color: AppColors.outline),
        ),
        const SizedBox(height: 12),
        const TonalCard(
          color: AppColors.surfaceLow,
          child: Column(
            children: [
              _Activity(
                icon: Icons.camera_alt_outlined,
                title: 'Wheat Scan: North Field',
                detail: 'Healthy',
                time: '2h ago',
              ),
              Divider(height: 24),
              _Activity(
                icon: Icons.payments_outlined,
                title: 'Mandi Update: Lahore',
                detail: 'Rates increased by PKR 50/40kg',
                time: '5h ago',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Lahore Mandi Rates'),
        const SizedBox(height: 12),
        ...MockData.rates
            .take(2)
            .map(
              (rate) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TonalCard(
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.surfaceHigh,
                        child: Icon(
                          Icons.eco_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rate.crop,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              rate.market,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            rate.price,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            rate.change,
                            style: TextStyle(
                              fontSize: 12,
                              color: rate.isUp
                                  ? AppColors.success
                                  : AppColors.error,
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
  );

  static void _switchTab(BuildContext context, int index) {
    FarmerShell.maybeOf(context)?.selectTab(index);
  }

  static void _showNotifications(
    BuildContext context,
  ) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle('Notifications'),
            SizedBox(height: 16),
            PrototypeNotice(
              message:
                  'Warehouse humidity is slightly elevated. Fans have been activated.',
              icon: Icons.warning_amber,
            ),
            SizedBox(height: 12),
            PrototypeNotice(
              message: 'Lahore wheat rate increased by 1.2%.',
              icon: Icons.trending_up,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color = AppColors.primary,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => TonalCard(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
    onTap: onTap,
    child: Column(
      children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _Activity extends StatelessWidget {
  const _Activity({
    required this.icon,
    required this.title,
    required this.detail,
    required this.time,
  });
  final IconData icon;
  final String title;
  final String detail;
  final String time;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        backgroundColor: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              detail,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      Text(
        time,
        style: const TextStyle(fontSize: 10, color: AppColors.outline),
      ),
    ],
  );
}
