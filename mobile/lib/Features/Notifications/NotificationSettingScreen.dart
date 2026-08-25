import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  final Map<String, bool> _categories = {
    'Orders': true,
    'Mandi Rates': true,
    'Disease Alerts': true,
    'Marketplace': true,
    'Inventory': false,
    'Community': true,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Notification Settings')),
      body: ListView(
        children: _categories.keys.map((cat) {
          return SwitchListTile(
            title: Text(cat, style: const TextStyle(fontSize: 14)),
            value: _categories[cat]!,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => setState(() => _categories[cat] = v),
          );
        }).toList(),
      ),
    );
  }
}