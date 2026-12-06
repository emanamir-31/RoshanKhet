import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppStatusChip.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/MarketplaceService.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  List<dynamic> _listings = [];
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
      final data = await MarketplaceService().getMyListings();
      if (!mounted) return;
      setState(() { _listings = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = InputValidators.apiError(e); _isLoading = false; });
    }
  }

  ChipType _typeFor(String status) {
    switch (status) {
      case 'ACTIVE': return ChipType.success;
      case 'PENDING_APPROVAL': return ChipType.warning;
      case 'REJECTED': return ChipType.error;
      case 'SOLD': return ChipType.neutral;
      case 'INACTIVE': return ChipType.neutral;
      default: return ChipType.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = context.isUrdu;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('My Listings', 'میری فہرستیں')),
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _listings.isEmpty
          ? AppEmptyState(
              icon: Icons.list_alt,
              title: context.l10n('No listings yet', 'ابھی کوئی اشتہار نہیں'),
              message: context.l10n(
                'Create your first listing from the Marketplace tab.',
                'مارکیٹ پلیس ٹیب سے اپنا پہلا اشتہار بنائیں۔',
              ),
            )
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _listings.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final item = _listings[i];
            final status = item['status'] ?? '';
            return AppCard(
              child: Row(
                children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.grass, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${context.money(item['price'])} / ${context.unitLabel(item['quantity_unit'])}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        if (status == 'REJECTED' && item['rejection_reason'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            context.l10n(
                              'Reason: ${item['rejection_reason']}',
                              'وجہ: ${item['rejection_reason']}',
                            ),
                            style: const TextStyle(fontSize: 11, color: AppColors.error),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppStatusChip(
                    label: AppStrings.listingStatus(status, isUrdu: isUrdu),
                    type: _typeFor(status),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}