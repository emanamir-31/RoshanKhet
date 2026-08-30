import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/MandiService.dart';

class MandiHomeScreen extends StatefulWidget {
  const MandiHomeScreen({super.key});

  @override
  State<MandiHomeScreen> createState() => _MandiHomeScreenState();
}

class _MandiHomeScreenState extends State<MandiHomeScreen> {
  List<dynamic> _rates = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await MandiService().getCurrentPrices();
      setState(() { _rates = data; _isLoading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Mandi Rates')),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _rates.isEmpty
          ? const AppEmptyState(icon: Icons.trending_up, title: 'No rates available yet')
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _rates.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = _rates[i];
            final commodityName = r['commodity']?['name'] ?? 'Unknown';
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$commodityName — ${r['city'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('PKR ${r['average_price'] ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.accentDark)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Min: PKR ${r['min_price'] ?? '-'}  ·  Max: PKR ${r['max_price'] ?? '-'}  /  ${r['unit'] ?? ''}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text('${r['market_name'] ?? ''} · ${r['price_date'] ?? ''}',
                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}