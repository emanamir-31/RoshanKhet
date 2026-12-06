import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/MarketplaceService.dart';
import 'CreateListingScreen.dart';
import 'MyListingsScreen.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  State<MarketplaceHomeScreen> createState() => MarketplaceHomeScreenState();
}

class MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  List<dynamic> _listings = [];
  bool _isLoading = true;
  String? _error;

  void refresh() => _loadListings();

  @override
  void initState() {
    super.initState();
    _loadListings();
  }

  Future<void> _loadListings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await MarketplaceService().getListings();
      setState(() {
        _listings = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = InputValidators.apiError(e);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Marketplace', 'منڈی / مارکیٹ پلیس')),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LanguageToggleButton(compact: true),
          ),
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: context.l10n('My Listings', 'میری فہرستیں'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MyListingsScreen()),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _loadListings)
          : _listings.isEmpty
          ? RefreshIndicator(
        onRefresh: _loadListings,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              child: AppEmptyState(
                icon: Icons.storefront_outlined,
                title: context.l10n('No approved listings yet', 'ابھی کوئی منظور شدہ اشتہار موجود نہیں'),
                message: context.l10n(
                  'Pull down to refresh. New listings appear after admin approval.',
                  'تازہ کرنے کے لیے نیچے کھینچیں۔ نئے اشتہارات ایڈمن کی منظوری کے بعد ظاہر ہوتے ہیں۔',
                ),
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadListings,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _listings.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final item = _listings[i];
            final unit = context.unitLabel(item['quantity_unit']);
            return AppCard(
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.grass,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${context.money(item['price'])} / $unit',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.accentDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n(
                            '${item['quantity']} ${item['quantity_unit'] ?? ''} available',
                            '${item['quantity']} $unit دستیاب',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            Text(
                              ' ${item['city'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          final created = await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateListingScreen()),
          );
          if (created == true) _loadListings();
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          context.l10n('New Listing', 'نیا اشتہار'),
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}
