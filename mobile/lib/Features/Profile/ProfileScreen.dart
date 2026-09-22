import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Network/AuthServices.dart';
import 'SettingsScreen.dart';
import 'EditProfileScreen.dart';
import 'FarmInformationScreen.dart';
import 'ActivityHistoryScreen.dart';
import 'HelpSupportScreen.dart';
import '../Feedback/SubmitFeedbackScreen.dart';
import '../Forums/ForumsScreen.dart';
import '../../Core/Routing/RouteNames.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ProfileService().getMe();
      if (mounted) setState(() { _profile = data; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?['full_name'] ?? 'User';
    final role = (_profile?['role'] as String?)?.toLowerCase() ?? '';
    final isFarmer = role == 'farmer';
    final subtitle = [
      if (_profile?['city'] != null) _profile!['city'],
      if (_profile?['province'] != null) _profile!['province'],
    ].join(', ');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: [
                  const CircleAvatar(radius: 44, backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.person, size: 44, color: AppColors.primary)),
                  const SizedBox(height: 12),
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _tile(context, Icons.edit_outlined, 'Edit Profile', () async {
              if (_profile == null) return;
              final updated = await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => EditProfileScreen(profile: _profile!)),
              );
              if (updated == true) _load();
            }),

            // Sirf Farmer ke liye:
            if (isFarmer)
              _tile(context, Icons.agriculture_outlined, 'Farm Information',
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FarmInformationScreen()))),

            _tile(context, Icons.forum_outlined, 'Community',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForumsScreen()))),

            _tile(context, Icons.history, 'Activity History',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActivityHistoryScreen()))),
            _tile(context, Icons.feedback_outlined, 'Submit Feedback',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubmitFeedbackScreen()))),
            _tile(context, Icons.settings_outlined, 'Settings',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
            _tile(context, Icons.help_outline, 'Help & Support',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),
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
            onPressed: () async {
              Navigator.pop(context);
              await AuthService().logout();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
            },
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