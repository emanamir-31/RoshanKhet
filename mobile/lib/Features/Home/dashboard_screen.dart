import '../../Core/Network/WeatherController.dart';
import 'WeatherCard.dart';
import 'package:flutter/material.dart';
import '../../Core/Validation/input_validators.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Routing/RouteNames.dart';
import '../../Core/Widgets/prototype_widgets.dart';
import '../../Core/Network/MandiService.dart';
import '../../Core/Network/ActivityService.dart';
import '../Orders/OrdersListScreen.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Widgets/profile_avatar.dart';
import '../Notifications/NotificationListScreen.dart';
import 'farmer_shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  final _weather = WeatherController();
  List<dynamic> _rates = [];
  Map<String, dynamic>? _activity;
  bool _isLoading = true;
  String _userName = '';
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ProfileService.changes.addListener(_refreshProfile);
    _weather.refresh();
    _loadData();
  }

  void refreshWeather() =>
      _weather.refresh(force: false, requestPermission: false);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _weather.refresh(force: false, requestPermission: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ProfileService.changes.removeListener(_refreshProfile);
    _weather.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([_loadData(), _weather.refresh()]);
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
      // A later dashboard refresh can renew the profile URL after a network failure.
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        MandiService().getCurrentPrices(),
        ActivityService().getActivity(),
        ProfileService().getMe(),
      ]);
      if (!mounted) return;
      setState(() {
        _rates = (results[0] as List).take(2).toList();
        _activity = results[1] as Map<String, dynamic>;
        _userName = (results[2] as Map<String, dynamic>)['full_name'] ?? '';
        _profileImageUrl =
            (results[2] as Map<String, dynamic>)['profile_image'] as String?;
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
    return (a['diagnoses'] as List? ?? []).isEmpty &&
        (a['listings'] as List? ?? []).isEmpty &&
        (a['orders'] as List? ?? []).isEmpty &&
        (a['harvests'] as List? ?? []).isEmpty;
  }

  List<Widget> _buildActivityItems(BuildContext context) {
    final diagnoses = _activity!['diagnoses'] as List? ?? [];
    final orders = _activity!['orders'] as List? ?? [];
    final isUrdu = context.isUrdu;

    final items = <Widget>[];
    for (final d in diagnoses.take(2)) {
      items.add(
        _Activity(
          icon: Icons.camera_alt_outlined,
          title: context.l10n('Wheat Scan', 'گندم کی جانچ'),
          detail: AppStrings.diseaseName(
            d['predicted_disease']?.toString(),
            isUrdu: isUrdu,
          ),
          time: '',
        ),
      );
    }
    for (final o in orders.take(2)) {
      final status = AppStrings.orderStatus(
        '${o['status'] ?? ''}',
        isUrdu: isUrdu,
      );
      items.add(
        _Activity(
          icon: Icons.receipt_long_outlined,
          title: context.l10n('Order $status', 'آرڈر $status'),
          detail: context.money(o['total_amount'] ?? ''),
          time: '',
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
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenHeader(
      title: context.l10n('Roshan Khet', 'روشن کھیت'),
      avatar: ProfileAvatar(imageUrl: _profileImageUrl, size: 36),
      actions: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: LanguageToggleButton(compact: true),
        ),
        IconButton(
          tooltip: context.l10n('Notifications', 'اطلاعات'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationListScreen()),
          ),
          icon: const Icon(Icons.notifications_outlined),
        ),
        IconButton(
          tooltip: context.l10n('Inventory', 'اسٹاک / انوینٹری'),
          onPressed: () =>
              Navigator.of(context).pushNamed(RouteNames.inventory),
          icon: const Icon(Icons.inventory_2_outlined),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => FarmerShell.maybeOf(context)?.selectTab(2),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: const Icon(Icons.add),
    ),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: const DecorationImage(
                image: AssetImage('assets/images/dashboard-farm.jpg'),
                fit: BoxFit.cover,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.bottomLeft,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6012D1D)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n('Assalam-o-Alaikum,', 'السلام علیکم،'),
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _userName.isEmpty
                        ? context.l10n('Farmer', 'کسان')
                        : _userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n(
                      "Your farm's health is optimal today. Ready to manage your harvest?",
                      'آج آپ کے کھیت کی صحت بہترین ہے۔ کیا آپ اپنی فصل سنبھالنے کے لیے تیار ہیں؟',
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
          const SizedBox(height: 16),
          WeatherCard(controller: _weather),
          const SizedBox(height: 24),
          SectionTitle(context.l10n('Quick Actions', 'فوری اقدامات')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.center_focus_strong,
                  title: context.l10n('Scan Crop', 'فصل کی جانچ'),
                  subtitle: context.l10n(
                    'Identify diseases',
                    'بیماری کی شناخت',
                  ),
                  onTap: () => _switchTab(context, 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionCard(
                  icon: Icons.trending_up,
                  title: context.l10n('Check Mandi', 'منڈی کے نرخ'),
                  subtitle: context.l10n('Live crop rates', 'تازہ نرخ دیکھیں'),
                  color: AppColors.accentDark,
                  onTap: () => _switchTab(context, 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionCard(
                  icon: Icons.storefront_outlined,
                  title: context.l10n('Sell Wheat', 'گندم بیچیں'),
                  subtitle: context.l10n('Open market', 'کھلی منڈی'),
                  onTap: () => _switchTab(context, 3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionCard(
                  icon: Icons.receipt_long_outlined,
                  title: context.l10n('My Orders', 'میرے آرڈرز'),
                  subtitle: context.l10n('Order Summary', 'آرڈرز کا خلاصہ'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OrderListScreen()),
                  ),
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
                  'No recent activity yet.',
                  'ابھی کوئی حالیہ سرگرمی نہیں ہے۔',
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
          SectionTitle(context.l10n('Mandi Rates', 'منڈی کے نرخ')),
          const SizedBox(height: 12),
          if (_isLoading)
            const SizedBox()
          else if (_rates.isEmpty)
            Text(
              context.l10n('No rates available.', 'کوئی نرخ دستیاب نہیں ہیں۔'),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            )
          else
            ..._rates.map(
              (rate) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TonalCard(
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.surfaceHigh,
                        child: Icon(
                          Icons.eco_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.commodity(
                                rate['commodity']?['name']?.toString() ?? '',
                                isUrdu: context.isUrdu,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              rate['market_name'] ?? '',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        context.money(rate['average_price']),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  static void _switchTab(BuildContext context, int index) {
    FarmerShell.maybeOf(context)?.selectTab(index);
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
    required this.time,
  });
  final IconData icon;
  final String title;
  final String detail;
  final String time;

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
      Text(
        time,
        style: const TextStyle(fontSize: 10, color: AppColors.outline),
      ),
    ],
  );
}
