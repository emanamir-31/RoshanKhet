import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import 'BuyerHomeScreen.dart';
import 'BuyerMarketplaceScreen.dart';
import 'CartScreen.dart';
import '../Orders/OrdersListScreen.dart';
import '../Profile/ProfileScreen.dart';

class BuyerMainScreen extends StatefulWidget {
  const BuyerMainScreen({super.key});

  @override
  State<BuyerMainScreen> createState() => BuyerMainScreenState();

  static BuyerMainScreenState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<BuyerMainScreenState>();
}

class BuyerMainScreenState extends State<BuyerMainScreen> {
  int _selectedIndex = 0;
  final _marketplaceKey = GlobalKey<BuyerMarketplaceScreenState>();

  late final _screens = [
    const BuyerHomeScreen(),
    BuyerMarketplaceScreen(key: _marketplaceKey),
    const CartScreen(),
    const OrderListScreen(),
    const ProfileScreen(),
  ];

  void selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index == 1) _marketplaceKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: selectTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.primary,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: Colors.white70,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            label: context.l10n('Home', 'ہوم'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.storefront_outlined),
            label: context.l10n('Marketplace', 'مارکیٹ پلیس'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.shopping_cart_outlined),
            label: context.l10n('Cart', 'ٹوکری'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.receipt_long_outlined),
            label: context.l10n('Orders', 'آرڈرز'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            label: context.l10n('Profile', 'پروفائل'),
          ),
        ],
      ),
    );
  }
}
