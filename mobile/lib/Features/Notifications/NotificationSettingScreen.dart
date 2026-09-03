import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/NotificationService.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _isLoading = true;
  Map<String, bool> _prefs = {};

  final _labels = const {
    'order_notifications': 'Orders',
    'payment_notifications': 'Payments',
    'price_notifications': 'Mandi Rates',
    'disease_alert_notifications': 'Disease Alerts',
    'inventory_notifications': 'Inventory',
    'community_notifications': 'Community',
    'weather_notifications': 'Weather',
    'push_enabled': 'Push Notifications',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await NotificationService().getPreferences();
      setState(() {
        _prefs = { for (final key in _labels.keys) key: data[key] ?? true };
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _prefs = { for (final key in _labels.keys) key: true };
        _isLoading = false;
      });
    }
  }

  Future<void> _toggle(String key, bool value) async {
    setState(() => _prefs[key] = value);
    try {
      await NotificationService().updatePreferences({key: value});
    } catch (e) {
      // revert on failure
      setState(() => _prefs[key] = !value);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Update failed, try again')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Notification Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        children: _labels.entries.map((e) {
          return SwitchListTile(
            title: Text(e.value, style: const TextStyle(fontSize: 14)),
            value: _prefs[e.key] ?? true,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => _toggle(e.key, v),
          );
        }).toList(),
      ),
    );
  }
}