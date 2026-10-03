import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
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
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            label: 'Marketplace',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
