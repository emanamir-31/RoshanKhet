import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          ListTile(leading: Icon(Icons.email_outlined, color: AppColors.primary), title: Text('support@roshankhet.pk')),
          ListTile(leading: Icon(Icons.phone_outlined, color: AppColors.primary), title: Text('+92 300 1234567')),
          ListTile(leading: Icon(Icons.chat_outlined, color: AppColors.primary), title: Text('Live Chat (coming soon)')),
        ],
      ),
    );
  }
}