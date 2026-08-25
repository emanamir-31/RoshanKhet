import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  bool _darkMode = false;
  String _language = 'English';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Language'),
            subtitle: Text(_language),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => setState(() => _language = _language == 'English' ? 'اردو' : 'English'),
          ),
          SwitchListTile(
            title: const Text('Notifications'),
            value: _notifications,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => setState(() => _notifications = v),
          ),
          SwitchListTile(
            title: const Text('Dark Mode'),
            subtitle: const Text('Coming soon', style: TextStyle(fontSize: 11)),
            value: _darkMode,
            activeThumbColor: AppColors.primary,
            onChanged: null,
          ),
          const Divider(),
          ListTile(title: const Text('Privacy Policy'), trailing: const Icon(Icons.chevron_right, size: 18), onTap: () {}),
          ListTile(title: const Text('Terms and Conditions'), trailing: const Icon(Icons.chevron_right, size: 18), onTap: () {}),
          ListTile(title: const Text('Help and Support'), trailing: const Icon(Icons.chevron_right, size: 18), onTap: () {}),
        ],
      ),
    );
  }
}