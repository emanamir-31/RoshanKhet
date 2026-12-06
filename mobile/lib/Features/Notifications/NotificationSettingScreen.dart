import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Network/NotificationService.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _isLoading = true;
  final Set<String> _saving = {};
  String? _error;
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
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await NotificationService().getPreferences();
      if (!mounted) return;
      setState(() {
        _prefs = { for (final key in _labels.keys) key: data[key] ?? true };
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = AppLanguageController.instance.isUrdu
              ? 'اطلاعات کی ترتیبات لوڈ نہیں ہو سکیں۔'
              : 'Could not load notification settings.';
          _isLoading = false;
        });
      }
    }
  }

  String _labelFor(BuildContext context, String key) {
    switch (key) {
      case 'order_notifications':
        return context.l10n('Orders', 'آرڈرز');
      case 'payment_notifications':
        return context.l10n('Payments', 'ادائیگیاں');
      case 'price_notifications':
        return context.l10n('Mandi Rates', 'منڈی کے نرخ');
      case 'disease_alert_notifications':
        return context.l10n('Disease Alerts', 'بیماری کے انتباہات');
      case 'inventory_notifications':
        return context.l10n('Inventory', 'اسٹاک / انوینٹری');
      case 'community_notifications':
        return context.l10n('Community', 'کمیونٹی');
      case 'weather_notifications':
        return context.l10n('Weather', 'موسم');
      case 'push_enabled':
        return context.l10n('Push Notifications', 'پش اطلاعات');
      default:
        return _labels[key] ?? key;
    }
  }

  Future<void> _toggle(String key, bool value) async {
    if (_saving.contains(key)) return;
    final previous = _prefs[key] ?? false;
    setState(() { _saving.add(key); _prefs[key] = value; });
    try {
      await NotificationService().updatePreferences({key: value});
    } catch (_) {
      if (!mounted) return;
      setState(() => _prefs[key] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n('Update failed, try again', 'اپڈیٹ ناکام ہو گئی، دوبارہ کوشش کریں')),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Notification Settings', 'اطلاعات کی ترتیبات')),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(
                    onPressed: _load,
                    child: Text(context.l10n('Retry', 'دوبارہ کوشش کریں')),
                  ),
                ],
              ),
            )
          : ListView(
        children: _labels.keys.map((key) {
          return SwitchListTile(
            title: Text(_labelFor(context, key), style: const TextStyle(fontSize: 14)),
            value: _prefs[key] ?? true,
            activeThumbColor: AppColors.primary,
            onChanged: _saving.contains(key) ? null : (v) => _toggle(key, v),
          );
        }).toList(),
      ),
    );
  }
}