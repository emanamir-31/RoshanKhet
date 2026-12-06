import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/NotificationService.dart';
import 'NotificationSettingScreen.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  List<dynamic> _notifications = [];
  bool _isLoading = true;
  bool _markingRead = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await NotificationService().getNotifications();
      if (!mounted) return;
      setState(() { _notifications = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = InputValidators.apiError(e); _isLoading = false; });
    }
  }

  Future<void> _markAllRead() => _markRead();

  Future<void> _markRead([String? id]) async {
    if (_markingRead) return;
    setState(() => _markingRead = true);
    try {
      if (id == null) {
        await NotificationService().markAllAsRead();
      } else {
        await NotificationService().markAsRead(id);
      }
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(InputValidators.apiError(error))));
    } finally {
      if (mounted) setState(() => _markingRead = false);
    }
  }

  IconData _iconFor(String type) {
    switch (type.toLowerCase()) {
      case 'order': return Icons.local_shipping_outlined;
      case 'mandi': case 'market_price': return Icons.trending_up;
      case 'disease': return Icons.warning_amber_rounded;
      case 'marketplace': case 'listing': return Icons.storefront_outlined;
      case 'inventory': return Icons.inventory_2_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Notifications', 'اطلاعات')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _notifications.isEmpty
          ? AppEmptyState(
              icon: Icons.notifications_none,
              title: context.l10n('No notifications yet', 'ابھی کوئی اطلاع نہیں ہے'),
            )
          : Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _markingRead ? null : _markAllRead,
              child: Text(context.l10n('Mark all as read', 'سب کو پڑھا ہوا نشان زد کریں')),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _notifications.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = _notifications[i];
                  final isRead = n['is_read'] == true;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: _markingRead || isRead || n['public_id'] == null
                        ? null : () => _markRead(n['public_id'].toString()),
                    leading: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                      child: Icon(_iconFor(n['notification_type'] ?? ''), color: AppColors.primary, size: 20),
                    ),
                    title: Text(n['title'] ?? '',
                        style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold, fontSize: 13)),
                    subtitle: Text(n['body'] ?? '', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    trailing: isRead
                        ? null
                        : Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle)),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}