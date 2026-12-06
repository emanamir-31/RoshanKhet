import 'package:flutter/material.dart';
import 'package:roshan_khet/Features/Profile/ProfileScreen.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../DiseaseDetection/ScanIntroScreen.dart';
import '../Mandi/MandiHomeScreen.dart';
import 'dashboard_screen.dart';
import '../Marketplace/MarketplaceHomeScreen.dart';
import '../Forums/ForumsScreen.dart';

class FarmerShell extends StatefulWidget {
  const FarmerShell({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  State<FarmerShell> createState() => FarmerShellState();

  static FarmerShellState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<FarmerShellState>();
}

class FarmerShellState extends State<FarmerShell> {
  late int _index = widget.initialIndex.clamp(0, 4);
  final _dashboardKey = GlobalKey<DashboardScreenState>();
  final _marketplaceKey = GlobalKey<MarketplaceHomeScreenState>();

  late final _pages = [
    DashboardScreen(key: _dashboardKey),
    const MandiHomeScreen(),
    const ScanIntroScreen(),
    MarketplaceHomeScreen(key: _marketplaceKey),
    const ForumsScreen(),
    const ProfileScreen(),
  ];

  void selectTab(int index) {
    final nextIndex = index.clamp(0, 5);
    setState(() => _index = nextIndex);
    if (nextIndex == 0) _dashboardKey.currentState?.refreshWeather();
    if (nextIndex == 3) _marketplaceKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _index, children: _pages),
    bottomNavigationBar: NavigationBar(
      height: 68,
      selectedIndex: _index,
      onDestinationSelected: selectTab,
      backgroundColor: AppColors.surfaceContainer,
      indicatorColor: AppColors.primaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home, color: Color(0xFF86AF99)),
          label: context.l10n('Home', 'ہوم'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.trending_up),
          selectedIcon: const Icon(Icons.trending_up, color: Color(0xFF86AF99)),
          label: context.l10n('Mandi', 'منڈی'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.center_focus_strong_outlined),
          selectedIcon: const Icon(
            Icons.center_focus_strong,
            color: Color(0xFF86AF99),
          ),
          label: context.l10n('Scan', 'اسکین'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.storefront_outlined),
          selectedIcon: const Icon(Icons.storefront, color: Color(0xFF86AF99)),
          label: context.l10n('Market', 'مارکیٹ'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.forum_outlined),
          selectedIcon: const Icon(Icons.forum, color: Color(0xFF86AF99)),
          label: context.l10n('Forums', 'فورمز'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person, color: Color(0xFF86AF99)),
          label: context.l10n('Profile', 'پروفائل'),
        ),
      ],
    ),
  );
}
