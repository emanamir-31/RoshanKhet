import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Widgets/profile_avatar.dart';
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
  const ProfileScreen({super.key, this.signOut, this.service});
  final Future<void> Function()? signOut;
  final ProfileService? service;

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
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final data = await (widget.service ?? ProfileService()).getMe();
      if (mounted) {
        setState(() {
          _profile = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = AppLanguageController.instance.isUrdu
              ? 'آپ کی پروفائل لوڈ نہیں ہو سکی۔ دوبارہ کوشش کے لیے ٹیپ کریں۔'
              : 'Could not load your profile. Tap to retry.';
        });
      }
    }
  }

  Future<void> _editProfile() async {
    if (_profile == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditProfileScreen(profile: _profile!, service: widget.service),
      ),
    );
    if (updated == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?['full_name'] ?? context.l10n('User', 'صارف');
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
                  const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguageToggleButton(),
                  ),
                  const SizedBox(height: 8),
                  if (_error != null)
                    ListTile(
                      title: Text(_error!),
                      trailing: const Icon(Icons.refresh),
                      onTap: _load,
                    ),
                  Center(
                    child: Column(
                      children: [
                        InkWell(
                          onTap: _editProfile,
                          borderRadius: BorderRadius.circular(48),
                          child: ProfileAvatar(
                            imageUrl: _profile?['profile_image'] as String?,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _profile == null ? null : _editProfile,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: Text(
                            context.l10n(
                              'Add / change photo',
                              'تصویر شامل یا تبدیل کریں',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  _tile(
                    context,
                    Icons.edit_outlined,
                    context.l10n('Edit Profile', 'پروفائل میں ترمیم کریں'),
                    _editProfile,
                  ),

                  if (isFarmer)
                    _tile(
                      context,
                      Icons.agriculture_outlined,
                      context.l10n('Farm Information', 'فارم کی معلومات'),
                      () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FarmInformationScreen(),
                        ),
                      ),
                    ),

                  _tile(
                    context,
                    Icons.forum_outlined,
                    context.l10n('Community', 'کمیونٹی'),
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ForumsScreen()),
                    ),
                  ),

                  _tile(
                    context,
                    Icons.history,
                    context.l10n('Activity History', 'سرگرمیوں کی تاریخ'),
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ActivityHistoryScreen(),
                      ),
                    ),
                  ),
                  _tile(
                    context,
                    Icons.feedback_outlined,
                    context.l10n('Submit Feedback', 'رائے جمع کروائیں'),
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SubmitFeedbackScreen(),
                      ),
                    ),
                  ),
                  _tile(
                    context,
                    Icons.settings_outlined,
                    context.l10n('Settings', 'ترتیبات'),
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                  ),
                  _tile(
                    context,
                    Icons.help_outline,
                    context.l10n('Help & Support', 'مدد اور معاونت'),
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const HelpSupportScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _tile(
                    context,
                    Icons.logout,
                    context.l10n('Logout', 'لاگ آؤٹ'),
                    () => _confirmLogout(context),
                    color: AppColors.error,
                    isLogout: true,
                  ),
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
        title: Text(context.l10n('Logout?', 'لاگ آؤٹ کریں؟')),
        content: Text(
          context.l10n(
            'Are you sure you want to logout?',
            'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n('Cancel', 'منسوخ کریں')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              context.l10n('Logout', 'لاگ آؤٹ'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (confirmed != true) {
      setState(() => _loggingOut = false);
      return;
    }
    setState(() => _signingOut = true);
    try {
      await (widget.signOut ?? AuthService().logout)();
      if (!context.mounted) return;
      setState(() => _profile = null);
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
    } catch (_) {
      if (!context.mounted) return;
      setState(() {
        _loggingOut = false;
        _signingOut = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n(
              'Could not sign out. Please try again.',
              'سائن آؤٹ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
            ),
          ),
        ),
      );
    }
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? color,
    bool isLogout = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.textPrimary),
      title: Text(
        label,
        style: TextStyle(fontSize: 14, color: color ?? AppColors.textPrimary),
      ),
      trailing: isLogout && _signingOut
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : color == null
          ? const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textSecondary,
            )
          : null,
      onTap: isLogout && _loggingOut ? null : onTap,
    );
  }
}
