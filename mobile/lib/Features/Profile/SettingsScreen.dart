import 'HelpSupportScreen.dart';
import '../Notifications/NotificationSettingScreen.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final bool _darkMode = false;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Language'),
            subtitle: const Text('English; other languages are not available yet'),
            enabled: false,
          ),
          ListTile(title: const Text('Notifications'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()))),
          SwitchListTile(
            title: const Text('Dark Mode'),
            subtitle: const Text('Coming soon', style: TextStyle(fontSize: 11)),
            value: _darkMode,
            activeThumbColor: AppColors.primary,
            onChanged: null,
          ),
          const Divider(),
          ListTile(title: const Text('Privacy Policy'), subtitle: const Text('Not available yet'), enabled: false),
          ListTile(title: const Text('Terms and Conditions'), subtitle: const Text('Not available yet'), enabled: false),
          ListTile(title: const Text('Help and Support'), trailing: const Icon(Icons.chevron_right, size: 18), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),
        ],
      ),
    );
  }
}