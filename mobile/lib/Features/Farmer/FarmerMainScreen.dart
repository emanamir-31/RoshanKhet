import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../DiseaseDetection/ScanIntroScreen.dart';
import 'FarmerHomeScreen.dart';

class FarmerMainScreen extends StatefulWidget {
  const FarmerMainScreen({super.key});

  @override
  State<FarmerMainScreen> createState() => _FarmerMainScreenState();
}

class _FarmerMainScreenState extends State<FarmerMainScreen> {
  int _selectedIndex = 0;

  final _screens = const [
    FarmerHomeScreen(),
    Center(child: Text('Mandi Rates')),      // Day 5 mein banega
    ScanIntroScreen(),
    Center(child: Text('Marketplace')),      // Day 6 mein banega
    Center(child: Text('Profile')),          // Day 9 mein banega
  ];

  void _onTap(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        onPressed: () => _onTap(2),
        child: const Icon(Icons.camera_alt, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: AppColors.primary,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.home_outlined, Icons.home, 'Home', 0),
            _navItem(Icons.trending_up_outlined, Icons.trending_up, 'Mandi', 1),
            const SizedBox(width: 40), // FAB ke liye jagah
            _navItem(Icons.storefront_outlined, Icons.storefront, 'Market', 3),
            _navItem(Icons.person_outline, Icons.person, 'Profile', 4),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData outlined, IconData filled, String label, int index) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onTap(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSelected ? filled : outlined,
                color: isSelected ? AppColors.accent : Colors.white70, size: 24),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 11, color: isSelected ? AppColors.accent : Colors.white70)),
          ],
        ),
      ),
    );
  }
}