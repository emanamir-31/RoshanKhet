import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import 'SettingsScreen.dart';
import '../Feedback/SubmitFeedbackScreen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: const [
                  CircleAvatar(radius: 44, backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.person, size: 44, color: AppColors.primary)),
                  SizedBox(height: 12),
                  Text('Abdullah Khan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Green Valley Farm · Islamabad', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _tile(context, Icons.edit_outlined, 'Edit Profile', () {}),
            _tile(context, Icons.agriculture_outlined, 'Farm Information', () {}),
            _tile(context, Icons.history, 'Activity History', () {}),
            _tile(context, Icons.bookmark_border, 'Saved Items', () {}),
            _tile(context, Icons.feedback_outlined, 'Submit Feedback',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubmitFeedbackScreen()))),
            _tile(context, Icons.settings_outlined, 'Settings',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
            _tile(context, Icons.help_outline, 'Help & Support', () {}),
            const SizedBox(height: 12),
            _tile(context, Icons.logout, 'Logout', () => _confirmLogout(context), color: AppColors.error),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.textPrimary),
      title: Text(label, style: TextStyle(fontSize: 14, color: color ?? AppColors.textPrimary)),
      trailing: color == null ? const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary) : null,
      onTap: onTap,
    );
  }
}