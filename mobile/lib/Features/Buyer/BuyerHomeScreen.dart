import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/prototype_widgets.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Widgets/profile_avatar.dart';
import '../../Core/Network/ActivityService.dart';
import '../../Core/Network/MarketplaceService.dart';
import 'ListingDetailScreen.dart';
import '../Notifications/NotificationListScreen.dart';
import 'BuyerMainScreen.dart';
import '../Forums/ForumsScreen.dart';

class BuyerHomeScreen extends StatefulWidget {
  const BuyerHomeScreen({super.key});

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  String _userName = '';
  String? _profileImageUrl;
  Map<String, dynamic>? _activity;
  List<dynamic> _listings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    ProfileService.changes.addListener(_refreshProfile);
    _loadData();
  }

  @override
  void dispose() {
    ProfileService.changes.removeListener(_refreshProfile);
    super.dispose();
  }

  Future<void> _refreshProfile() async {
    try {
      final profile = await ProfileService().getMe();
      if (mounted) {
        setState(() {
          _userName = profile['full_name'] ?? '';
          _profileImageUrl = profile['profile_image'] as String?;
        });
      }
    } catch (_) {
      // Keep the current header until the next successful refresh.
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ProfileService().getMe(),
        ActivityService().getActivity(),
        MarketplaceService().getListings(),
      ]);
      if (!mounted) return;
      setState(() {
        _userName = (results[0] as Map<String, dynamic>)['full_name'] ?? '';
        _profileImageUrl =
            (results[0] as Map<String, dynamic>)['profile_image'] as String?;
        _activity = results[1] as Map<String, dynamic>;
        _listings = (results[2] as List).take(4).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(InputValidators.apiError(e)),
          action: SnackBarAction(
            label: context.l10n('Retry', 'دوبارہ کوشش کریں'),
            onPressed: _loadData,
          ),
        ),
      );
    }
  }

  bool _isActivityEmpty() {
    if (_activity == null) return true;
    final a = _activity!;
    return (a['orders'] as List? ?? []).isEmpty;
  }

  List<Widget> _buildActivityItems(BuildContext context) {
    final orders = _activity!['orders'] as List? ?? [];
    final items = <Widget>[];
    final isUrdu = context.isUrdu;
    for (final o in orders.take(3)) {
      final status = AppStrings.orderStatus(
        '${o['status'] ?? ''}',
        isUrdu: isUrdu,
      );
      items.add(
        _Activity(
          icon: Icons.receipt_long_outlined,
          title: context.l10n('Order $status', 'آرڈر $status'),
          detail: context.money(o['total_amount'] ?? ''),
        ),
      );
    }
    final result = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      result.add(items[i]);
      if (i != items.length - 1) result.add(const Divider(height: 24));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ScreenHeader(
        title: context.l10n('Roshan Khet', 'روشن کھیت'),
        avatar: ProfileAvatar(imageUrl: _profileImageUrl, size: 36),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: LanguageToggleButton(compact: true),
          ),
          IconButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ForumsScreen())),
            icon: const Icon(Icons.forum_outlined),
            tooltip: context.l10n('Community', 'کمیونٹی'),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationListScreen()),
            ),
            icon: const Icon(Icons.notifications_outlined),
            tooltip: context.l10n('Notifications', 'اطلاعات'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 180),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n('Assalam-o-Alaikum,', 'السلام علیکم،'),
                      style: const TextStyle(
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _isLoading
                          ? context.l10n('Buyer', 'خریدار')
                          : (_userName.isEmpty
                                ? context.l10n('Buyer', 'خریدار')
                                : _userName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n(
                        'Find fresh produce directly from local farmers.',
                        'مقامی کسانوں سے براہِ راست تازہ اجناس خریدیں۔',
                      ),
                      style: const TextStyle(
                        color: Color(0xFFB9D9C7),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SectionTitle(context.l10n('Quick Actions', 'فوری اقدامات')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.storefront_outlined,
                    title: context.l10n('Browse Market', 'مارکیٹ دیکھیں'),
                    subtitle: context.l10n('All products', 'تمام مصنوعات'),
                    onTap: () => _switchTab(context, 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.shopping_cart_outlined,
                    title: context.l10n('My Cart', 'میری ٹوکری'),
                    subtitle: context.l10n('Review items', 'اشیاء دیکھیں'),
                    color: AppColors.accentDark,
                    onTap: () => _switchTab(context, 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.receipt_long_outlined,
                    title: context.l10n('My Orders', 'میرے آرڈرز'),
                    subtitle: context.l10n('Track orders', 'آرڈرز ٹریک کریں'),
                    onTap: () => _switchTab(context, 3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SectionTitle(
              context.l10n('Recent Activity', 'حالیہ سرگرمی'),
              trailing: const Icon(Icons.history, color: AppColors.outline),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_isActivityEmpty())
              TonalCard(
                color: AppColors.surfaceLow,
                child: Text(
                  context.l10n(
                    'No recent orders yet.',
                    'ابھی کوئی حالیہ آرڈر نہیں ہے۔',
                  ),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              )
            else
              TonalCard(
                color: AppColors.surfaceLow,
                child: Column(children: _buildActivityItems(context)),
              ),
            const SizedBox(height: 24),
            SectionTitle(context.l10n('Featured Products', 'نمایاں مصنوعات')),
            const SizedBox(height: 12),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_listings.isEmpty)
              Text(
                context.l10n(
                  'No products available yet.',
                  'ابھی کوئی مصنوعات دستیاب نہیں ہیں۔',
                ),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _listings.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, i) {
                  final p = _listings[i];
                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ListingDetailScreen(product: p),
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.grass,
                                  color: AppColors.primary,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p['title'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${context.money(p['price'])} / ${context.unitLabel(p['quantity_unit'])}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.accentDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  static void _switchTab(BuildContext context, int index) {
    BuyerMainScreen.maybeOf(context)?.selectTab(index);
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color = AppColors.primary,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => TonalCard(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
    onTap: onTap,
    child: Column(
      children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _Activity extends StatelessWidget {
  const _Activity({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        backgroundColor: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              detail,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
