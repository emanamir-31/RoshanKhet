import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppStatusChip.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class DiagnosisHistoryScreen extends StatefulWidget {
  const DiagnosisHistoryScreen({super.key});

  @override
  State<DiagnosisHistoryScreen> createState() =>
      _DiagnosisHistoryScreenState();
}

class _DiagnosisHistoryScreenState extends State<DiagnosisHistoryScreen> {
  bool _isLoading = false;
  bool _hasError = false;

  final mockHistory = const [
    {'name': 'Leaf Rust', 'confidence': '91%', 'date': 'Today', 'status': ChipType.warning},
    {'name': 'Healthy', 'confidence': '97%', 'date': 'Yesterday', 'status': ChipType.success},
    {'name': 'Stem Rust', 'confidence': '85%', 'date': '3 days ago', 'status': ChipType.error},
  ];

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Diagnosis History')),
      body: _isLoading
          ? const AppLoader()
          : _hasError
          ? AppErrorState(
        message: 'Unable to load diagnosis history.',
        onRetry: () {
          setState(() {
            _hasError = false;
            _isLoading = false;
          });
        },
      )
          : mockHistory.isEmpty
          ? const AppEmptyState(
        icon: Icons.history_outlined,
        title: 'No diagnosis history',
        message: 'Your previous crop diagnoses will appear here.',
      )
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: mockHistory.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = mockHistory[i];

          return AppCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.eco_outlined,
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
                        item['name'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item['confidence']} · ${item['date']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppStatusChip(
                  label: item['name'] == 'Healthy'
                      ? 'Healthy'
                      : 'Attention',
                  type: item['status'] as ChipType,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}