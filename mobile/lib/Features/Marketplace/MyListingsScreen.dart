import 'package:flutter/material.dart';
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

  String _labelFor(String status) {
    switch (status) {
      case 'PENDING_APPROVAL': return 'Pending';
      case 'ACTIVE': return 'Active';
      case 'REJECTED': return 'Rejected';
      case 'SOLD': return 'Sold';
      case 'INACTIVE': return 'Inactive';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('My Listings')),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _listings.isEmpty
          ? const AppEmptyState(icon: Icons.list_alt, title: 'No listings yet', message: 'Create your first listing from the Marketplace tab.')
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
                        Text('PKR ${item['price']} / ${item['quantity_unit'] ?? ''}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        if (status == 'REJECTED' && item['rejection_reason'] != null) ...[
                          const SizedBox(height: 2),
                          Text('Reason: ${item['rejection_reason']}',
                              style: const TextStyle(fontSize: 11, color: AppColors.error)),
                        ],
                      ],
                    ),
                  ),
                  AppStatusChip(label: _labelFor(status), type: _typeFor(status)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}