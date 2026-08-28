import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import 'NotificationSettingScreen.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  bool _isLoading = false;
  bool _hasError = false;
  final List<Map<String, dynamic>> _notifications = [
    {'title': 'Order Dispatched', 'body': 'Your order #RK-20387 has been dispatched.', 'category': 'Orders', 'read': false, 'icon': Icons.local_shipping_outlined},
    {'title': 'Wheat prices up 3%', 'body': 'Wheat rates increased in Islamabad mandi.', 'category': 'Mandi Rates', 'read': false, 'icon': Icons.trending_up},
    {'title': 'Disease Alert', 'body': 'Leaf rust reported in your region.', 'category': 'Disease Alerts', 'read': true, 'icon': Icons.warning_amber_rounded},
    {'title': 'Listing Approved', 'body': 'Your "Fresh Wheat" listing is now live.', 'category': 'Marketplace', 'read': true, 'icon': Icons.storefront_outlined},
    {'title': 'Low Stock Alert', 'body': 'DAP Fertilizer is running low.', 'category': 'Inventory', 'read': true, 'icon': Icons.inventory_2_outlined},
  ];

  void _markAllRead() {
    setState(() {
      for (final n in _notifications) {
        n['read'] = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Notifications'),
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
          : _hasError
          ? AppErrorState(
        message: 'Unable to load notifications.',
        onRetry: () {
          setState(() {
            _hasError = false;
            _isLoading = false;
          });
        },
      )
          : _notifications.isEmpty
          ? const AppEmptyState(
        icon: Icons.notifications_none_outlined,
        title: 'No notifications',
        message: 'You are all caught up. New notifications will appear here.',
      )
          : Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all as read'),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _notifications.length,
              separatorBuilder: (_, __) =>
              const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = _notifications[i];

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    setState(() => n['read'] = true);
                  },
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      n['icon'] as IconData,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    n['title'] as String,
                    style: TextStyle(
                      fontWeight: (n['read'] as bool)
                          ? FontWeight.normal
                          : FontWeight.bold,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    n['body'] as String,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: (n['read'] as bool)
                      ? null
                      : Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}