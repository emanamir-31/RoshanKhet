import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/MandiService.dart';
import 'MandiMarketDetailScreen.dart';
import 'PriceAlertSheet.dart';

class MandiHomeScreen extends StatefulWidget {
  const MandiHomeScreen({super.key});

  @override
  State<MandiHomeScreen> createState() => _MandiHomeScreenState();
}

class _MandiHomeScreenState extends State<MandiHomeScreen> {
  List<dynamic> _rates = [];
  bool _isLoading = true;
  String? _error;
  final _searchController = TextEditingController();
  String _freshness = 'all';
  String _sort = 'market_az';
  String _city = 'all';
  DateTime? _asOfDate;

  String _dateValue(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  List<String> get _cities {
    final values =
        _rates
            .map((rate) => (rate['city'] ?? '').toString().trim())
            .where((city) => city.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return values;
  }

  List<dynamic> get _visibleRates {
    final query = _searchController.text.trim().toLowerCase();
    final result = _rates.where((rate) {
      final market = (rate['market_name'] ?? rate['market'] ?? '')
          .toString()
          .toLowerCase();
      final city = (rate['city'] ?? '').toString().toLowerCase();
      if (query.isNotEmpty && !market.contains(query) && !city.contains(query))
        return false;
      if (_city != 'all' &&
          _cities.contains(_city) &&
          city != _city.toLowerCase())
        return false;
      if (_freshness == 'today') return rate['is_today'] == true;
      if (_freshness == 'recent')
        return rate['has_price'] == true && rate['is_today'] != true;
      if (_freshness == 'no_data') return rate['has_price'] != true;
      return true;
    }).toList();
    num? price(dynamic rate) =>
        num.tryParse(rate['latest_price']?.toString() ?? '');
    result.sort((a, b) {
      final aName = (a['market_name'] ?? '').toString().toLowerCase();
      final bName = (b['market_name'] ?? '').toString().toLowerCase();
      if (_sort == 'market_za') return bName.compareTo(aName);
      if (_sort == 'newest')
        return (b['price_date'] ?? '').toString().compareTo(
          (a['price_date'] ?? '').toString(),
        );
      if (_sort == 'price_low' || _sort == 'price_high') {
        final ap = price(a);
        final bp = price(b);
        if (ap == null && bp == null) return aName.compareTo(bName);
        if (ap == null) return 1;
        if (bp == null) return -1;
        final compared = ap.compareTo(bp);
        return _sort == 'price_low' ? compared : -compared;
      }
      return aName.compareTo(bName);
    });
    return result;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n('Filter Mandi Rates', 'منڈی نرخ فلٹر کریں'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _cities.contains(_city) ? _city : 'all',
                decoration: InputDecoration(labelText: context.l10n('City', 'شہر')),
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text(context.l10n('All cities', 'تمام شہر')),
                  ),
                  ..._cities.map(
                    (city) => DropdownMenuItem(value: city, child: Text(city)),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _city = value);
                    setSheetState(() {});
                  }
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n('Rates as of date', 'تاریخ کے مطابق نرخ')),
                subtitle: Text(
                  _asOfDate == null
                      ? context.l10n('Latest available rates', 'تازہ ترین دستیاب نرخ')
                      : _dateValue(_asOfDate!),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_asOfDate != null)
                      IconButton(
                        tooltip: context.l10n('Use latest', 'تازہ ترین استعمال کریں'),
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() => _asOfDate = null);
                          setSheetState(() {});
                          _load();
                        },
                      ),
                    IconButton(
                      tooltip: context.l10n('Choose date', 'تاریخ منتخب کریں'),
                      icon: const Icon(Icons.calendar_month),
                      onPressed: () async {
                        final today = DateTime.now();
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: _asOfDate ?? today,
                          firstDate: today.subtract(const Duration(days: 59)),
                          lastDate: today,
                        );
                        if (selected != null) {
                          setState(() => _asOfDate = selected);
                          setSheetState(() {});
                          await _load();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _freshness,
                decoration: InputDecoration(labelText: context.l10n('Freshness', 'تازگی')),
                items: [
                  DropdownMenuItem(value: 'all', child: Text(context.l10n('All', 'تمام'))),
                  DropdownMenuItem(value: 'today', child: Text(context.l10n('Today', 'آج'))),
                  DropdownMenuItem(value: 'recent', child: Text(context.l10n('Recent', 'حالیہ'))),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _freshness = value);
                    setSheetState(() {});
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _sort,
                decoration: InputDecoration(labelText: context.l10n('Sort', 'ترتیب')),
                items: [
                  DropdownMenuItem(
                    value: 'market_az',
                    child: Text(context.l10n('Market A–Z', 'منڈی A–Z')),
                  ),
                  DropdownMenuItem(
                    value: 'market_za',
                    child: Text(context.l10n('Market Z–A', 'منڈی Z–A')),
                  ),
                  DropdownMenuItem(
                    value: 'price_low',
                    child: Text(context.l10n('Price Low → High', 'قیمت کم ← زیادہ')),
                  ),
                  DropdownMenuItem(
                    value: 'price_high',
                    child: Text(context.l10n('Price High → Low', 'قیمت زیادہ ← کم')),
                  ),
                  DropdownMenuItem(
                    value: 'newest',
                    child: Text(context.l10n('Newest price first', 'تازہ ترین قیمت پہلے')),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _sort = value);
                    setSheetState(() {});
                  }
                },
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n('Done', 'مکمل')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await MandiService().getCurrentPrices(
        date: _asOfDate == null ? null : _dateValue(_asOfDate!),
      );
      if (!mounted) return;
      setState(() {
        _rates = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = InputValidators.apiError(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _showPriceAlert() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const PriceAlertSheet(),
    );
    if (!mounted || created != true) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n('Price alert created.', 'قیمت کا الرٹ بنا دیا گیا۔'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = context.isUrdu;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Mandi Rates', 'منڈی کے نرخ')),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LanguageToggleButton(compact: true),
          ),
          TextButton.icon(
            onPressed: _showPriceAlert,
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(context.l10n('Set Price Alert', 'نرخ الرٹ')),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.l10n('Search market or city...', 'منڈی یا شہر تلاش کریں...'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _showFilters,
                  icon: const Icon(Icons.filter_list),
                  label: Text(context.l10n('Filter', 'فلٹر')),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const AppLoader()
                : _error != null
                ? AppErrorState(message: _error!, onRetry: _load)
                : _visibleRates.isEmpty
                ? AppEmptyState(
                    icon: Icons.trending_up,
                    title: context.l10n('No AMIS rates available yet', 'ابھی AMIS کے نرخ دستیاب نہیں ہیں'),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _visibleRates.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final r = _visibleRates[i];
                        final rawCommodity =
                            r['commodity']?['name']?.toString() ?? '';
                        final commodityName = rawCommodity.isEmpty
                            ? context.l10n('Unknown', 'نامعلوم')
                            : AppStrings.commodity(rawCommodity, isUrdu: isUrdu);
                        final freshness = r['is_today'] == true
                            ? context.l10n('Today', 'آج')
                            : context.l10n(
                                '${r['days_old'] ?? '-'} days old',
                                '${r['days_old'] ?? '-'} دن پرانا',
                              );
                        return GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MandiMarketDetailScreen(
                                market: Map<String, dynamic>.from(r as Map),
                              ),
                            ),
                          ),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '$commodityName — ${r['city'] ?? ''}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      context.money(r['latest_price']),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppColors.accentDark,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (r['min_price'] != null ||
                                    r['max_price'] != null)
                                  Text(
                                    [
                                      if (r['min_price'] != null)
                                        context.l10n(
                                          'Min: PKR ${r['min_price']}',
                                          'کم از کم: ${context.money(r['min_price'])}',
                                        ),
                                      if (r['max_price'] != null)
                                        context.l10n(
                                          'Max: PKR ${r['max_price']}',
                                          'زیادہ سے زیادہ: ${context.money(r['max_price'])}',
                                        ),
                                    ].join('  ·  '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                if (r['fqp'] != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    context.l10n(
                                      'FQP: PKR ${r['fqp']}',
                                      'اوسط معیار (FQP): ${context.money(r['fqp'])}',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 2),
                                Text(
                                  '${r['market_name']} · ${r['price_date']} · $freshness · AMIS',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
