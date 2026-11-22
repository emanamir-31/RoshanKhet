import 'package:flutter/material.dart';
import '../../Core/Validation/input_validators.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/DiseaseService.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class DiagnosisHistoryScreen extends StatefulWidget {
  const DiagnosisHistoryScreen({super.key});

  @override
  State<DiagnosisHistoryScreen> createState() => _DiagnosisHistoryScreenState();
}

class _DiagnosisHistoryScreenState extends State<DiagnosisHistoryScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final history = await DiseaseService().getHistory();
      if (!mounted) return;
      setState(() {
        _history = history;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = InputValidators.apiError(error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: const Text('Diagnosis History'),
    ),
    body: _loading
        ? const AppLoader()
        : _error != null
        ? AppErrorState(message: _error!, onRetry: _load)
        : _history.isEmpty
        ? const AppEmptyState(
            icon: Icons.history_outlined,
            title: 'No diagnosis history',
            message: 'Completed analyses will appear here.',
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _history.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final item = _history[index];
                final confidence = double.tryParse(
                  item['confidence']?.toString() ?? '',
                );
                final classified = item['inference_status'] == 'CLASSIFIED';
                return AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.eco_outlined, color: AppColors.primary),
                    ),
                    title: Text(
                      classified
                          ? (item['predicted_disease']?.toString() ??
                                'Diagnosis')
                          : (item['image_valid'] == false
                                ? 'Rejected image'
                                : 'Uncertain result'),
                    ),
                    subtitle: Text(
                      [
                        if (classified && confidence != null)
                          '${(confidence * 100).toStringAsFixed(1)}%',
                        item['inference_status']?.toString() ?? '',
                        item['created_at']?.toString() ?? '',
                      ].where((value) => value.isNotEmpty).join(' · '),
                    ),
                  ),
                );
              },
            ),
          ),
  );
}
