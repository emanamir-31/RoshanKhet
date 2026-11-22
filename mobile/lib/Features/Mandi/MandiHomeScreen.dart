import 'package:flutter/material.dart';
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
              const Text(
                'Filter Mandi Rates',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _cities.contains(_city) ? _city : 'all',
                decoration: const InputDecoration(labelText: 'City'),
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('All cities'),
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
                title: const Text('Rates as of date'),
                subtitle: Text(
                  _asOfDate == null
                      ? 'Latest available rates'
                      : _dateValue(_asOfDate!),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_asOfDate != null)
                      IconButton(
                        tooltip: 'Use latest',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() => _asOfDate = null);
                          setSheetState(() {});
                          _load();
                        },
                      ),
                    IconButton(
                      tooltip: 'Choose date',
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
                decoration: const InputDecoration(labelText: 'Freshness'),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'today', child: Text('Today')),
                  DropdownMenuItem(value: 'recent', child: Text('Recent')),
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
                decoration: const InputDecoration(labelText: 'Sort'),
                items: const [
                  DropdownMenuItem(
                    value: 'market_az',
                    child: Text('Market A–Z'),
                  ),
                  DropdownMenuItem(
                    value: 'market_za',
                    child: Text('Market Z–A'),
                  ),
                  DropdownMenuItem(
                    value: 'price_low',
                    child: Text('Price Low → High'),
                  ),
                  DropdownMenuItem(
                    value: 'price_high',
                    child: Text('Price High → Low'),
                  ),
                  DropdownMenuItem(
                    value: 'newest',
                    child: Text('Newest price first'),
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
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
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
    ).showSnackBar(const SnackBar(content: Text('Price alert created.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Mandi Rates'),
        actions: [
          TextButton.icon(
            onPressed: _showPriceAlert,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Set Price Alert'),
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
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search market or city...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _showFilters,
                  icon: const Icon(Icons.filter_list),
                  label: const Text('Filter'),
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
                ? const AppEmptyState(
                    icon: Icons.trending_up,
                    title: 'No AMIS rates available yet',
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _visibleRates.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final r = _visibleRates[i];
                        final commodityName =
                            r['commodity']?['name'] ?? 'Unknown';
                        final freshness = r['is_today'] == true
                            ? 'Today'
                            : '${r['days_old'] ?? '-'} days old';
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
                                    Text(
                                      '$commodityName — ${r['city'] ?? ''}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'PKR ${r['latest_price']}',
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
                                        'Min: PKR ${r['min_price']}',
                                      if (r['max_price'] != null)
                                        'Max: PKR ${r['max_price']}',
                                    ].join('  ·  '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                if (r['fqp'] != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'FQP: PKR ${r['fqp']}',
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
