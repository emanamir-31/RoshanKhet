import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/MarketplaceService.dart';
import 'ListingDetailScreen.dart';

class BuyerMarketplaceScreen extends StatefulWidget {
  const BuyerMarketplaceScreen({super.key});

  @override
  State<BuyerMarketplaceScreen> createState() => BuyerMarketplaceScreenState();
}

class BuyerMarketplaceScreenState extends State<BuyerMarketplaceScreen> {
  List<dynamic> _listings = [];
  bool _isLoading = true;
  String? _error;

  void refresh() => _load();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await MarketplaceService().getListings();
      if (!mounted) return;
      setState(() { _listings = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = InputValidators.apiError(e); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Marketplace', 'مارکیٹ پلیس')),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Center(child: LanguageToggleButton(compact: true)),
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _listings.isEmpty
          ? RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              child: AppEmptyState(
                icon: Icons.storefront_outlined,
                title: context.l10n('No products available yet', 'ابھی کوئی مصنوعات دستیاب نہیں'),
                message: context.l10n('Pull down to refresh the marketplace.', 'مارکیٹ پلیس تازہ کرنے کے لیے نیچے کھینچیں۔'),
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _load,
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _listings.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.78,
          ),
          itemBuilder: (context, i) {
            final p = _listings[i];
            return GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ListingDetailScreen(product: p)),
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
                          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                        child: const Center(child: Icon(Icons.grass, color: AppColors.primary, size: 32)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('${context.money(p['price'])} / ${context.unitLabel(p['quantity_unit'])}',
                              style: const TextStyle(fontSize: 12, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
