import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/ActivityService.dart';

class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  Map<String, dynamic>? _activity;
  bool _isLoading = true;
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
      final data = await ActivityService().getActivity();
      if (mounted) setState(() { _activity = data; _isLoading = false; });
    } catch (error) {
      if (mounted) setState(() { _error = InputValidators.apiError(error); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: AppLoader());
    final orders = _activity?['orders'] as List? ?? [];
    final diagnoses = _activity?['diagnoses'] as List? ?? [];
    final listings = _activity?['listings'] as List? ?? [];

    final isUrdu = context.isUrdu;
    final all = [
      ...orders.map((o) {
        final status = AppStrings.orderStatus('${o['status'] ?? ''}', isUrdu: isUrdu);
        return (
          context.l10n('Order $status', 'آرڈر $status'),
          context.money(o['total_amount'] ?? ''),
          Icons.receipt_long_outlined,
        );
      }),
      ...diagnoses.map((d) => (
        context.l10n('Wheat Scan', 'گندم کی جانچ'),
        AppStrings.diseaseName(d['predicted_disease']?.toString(), isUrdu: isUrdu),
        Icons.camera_alt_outlined,
      )),
      ...listings.map((l) => (
        context.l10n('Listing: ${l['title'] ?? ''}', 'اشتہار: ${l['title'] ?? ''}'),
        AppStrings.listingStatus('${l['status'] ?? ''}', isUrdu: isUrdu),
        Icons.storefront_outlined,
      )),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Activity History', 'سرگرمیوں کی تاریخ')),
      ),
      body: _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : all.isEmpty
          ? AppEmptyState(
              icon: Icons.history,
              title: context.l10n('No activity yet', 'ابھی کوئی سرگرمی نہیں ہے'),
            )
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: all.length,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (context, i) {
          final item = all[i];
          return ListTile(
            leading: Icon(item.$3, color: AppColors.primary),
            title: Text(item.$1),
            subtitle: Text(item.$2),
          );
        },
      ),
    );
  }
}