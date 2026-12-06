import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Help & Support', 'مدد اور معاونت')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const ListTile(leading: Icon(Icons.email_outlined, color: AppColors.primary), title: Text('support@roshankhet.pk')),
          const ListTile(leading: Icon(Icons.phone_outlined, color: AppColors.primary), title: Text('+92 300 1234567')),
          ListTile(
            leading: const Icon(Icons.chat_outlined, color: AppColors.primary),
            title: Text(context.l10n('Live Chat (coming soon)', 'لائیو چیٹ (جلد آ رہا ہے)')),
          ),
        ],
      ),
    );
  }
}