import 'HelpSupportScreen.dart';
import '../Notifications/NotificationSettingScreen.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final bool _darkMode = false;

  @override
  Widget build(BuildContext context) {
    final controller = AppLanguageController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isUrdu = controller.isUrdu;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            title: Text(isUrdu ? 'ترتیبات' : 'Settings'),
          ),
          body: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.language, color: AppColors.primary),
                title: Text(isUrdu ? 'زبان' : 'Language'),
                subtitle: Text(isUrdu ? 'اردو' : 'English'),
                trailing: const LanguageToggleButton(compact: true),
                onTap: controller.toggle,
              ),
              ListTile(
                title: Text(isUrdu ? 'اطلاعات' : 'Notifications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationSettingsScreen(),
                  ),
                ),
              ),
              SwitchListTile(
                title: Text(isUrdu ? 'ڈارک موڈ' : 'Dark Mode'),
                subtitle: Text(
                  isUrdu ? 'جلد آ رہا ہے' : 'Coming soon',
                  style: const TextStyle(fontSize: 11),
                ),
                value: _darkMode,
                activeThumbColor: AppColors.primary,
                onChanged: null,
              ),
              const Divider(),
              ListTile(
                title: Text(isUrdu ? 'رازداری کی پالیسی' : 'Privacy Policy'),
                subtitle: Text(isUrdu ? 'ابھی دستیاب نہیں' : 'Not available yet'),
                enabled: false,
              ),
              ListTile(
                title: Text(isUrdu ? 'شرائط و ضوابط' : 'Terms and Conditions'),
                subtitle: Text(isUrdu ? 'ابھی دستیاب نہیں' : 'Not available yet'),
                enabled: false,
              ),
              ListTile(
                title: Text(isUrdu ? 'مدد اور معاونت' : 'Help and Support'),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}