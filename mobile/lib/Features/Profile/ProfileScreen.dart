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
  const ProfileScreen({super.key, this.signOut});
  final Future<void> Function()? signOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _loggingOut = false;
  bool _signingOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ProfileService().getMe();
      if (mounted) setState(() { _profile = data; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = 'Could not load your profile. Tap to retry.'; });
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
            if (_error != null)
              ListTile(title: Text(_error!), trailing: const Icon(Icons.refresh), onTap: _load),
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

  Future<void> _confirmLogout(BuildContext context) async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (confirmed != true) { setState(() => _loggingOut = false); return; }
    setState(() => _signingOut = true);
    try {
      await (widget.signOut ?? AuthService().logout)();
      if (!context.mounted) return;
      setState(() => _profile = null);
      Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
    } catch (_) {
      if (!context.mounted) return;
      setState(() { _loggingOut = false; _signingOut = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not sign out. Please try again.')));
    }
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.textPrimary),
      title: Text(label, style: TextStyle(fontSize: 14, color: color ?? AppColors.textPrimary)),
      trailing: label == 'Logout' && _signingOut
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : color == null ? const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary) : null,
      onTap: label == 'Logout' && _loggingOut ? null : onTap,
    );
  }
}