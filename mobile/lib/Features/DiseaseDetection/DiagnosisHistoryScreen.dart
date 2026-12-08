import 'package:flutter/material.dart';
import '../../Core/Validation/input_validators.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Network/DiseaseService.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';
import 'scan_image.dart';
import 'DiagnosisResultScreen.dart';

class DiagnosisHistoryScreen extends StatefulWidget {
  const DiagnosisHistoryScreen({super.key, this.service});
  final DiseaseService? service;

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
      final history = await (widget.service ?? DiseaseService()).getHistory();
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
  Widget build(BuildContext context) {
    final isUrdu = context.isUrdu;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Diagnosis History', 'تشخیص کی تاریخ')),
      ),
      body: _loading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _history.isEmpty
          ? AppEmptyState(
              icon: Icons.history_outlined,
              title: context.l10n(
                'No diagnosis history',
                'تشخیص کی کوئی تاریخ نہیں',
              ),
              message: context.l10n(
                'Completed analyses will appear here.',
                'مکمل ہونے والے تجزیے یہاں ظاہر ہوں گے۔',
              ),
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
                  final classified =
                      item['inference_status'] == 'CLASSIFIED' &&
                      item['image_valid'] == true;
                  final statusStr = item['inference_status']?.toString() ?? '';
                  final pending =
                      item['rejection_code'] == 'ANALYSIS_PROCESSING';
                  final failed = item['rejection_code'] == 'ANALYSIS_FAILED';
                  return AppCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: item['image'] is String
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: ScanImage(
                                imagePath: item['image'],
                                height: 48,
                                width: 48,
                              ),
                            )
                          : const CircleAvatar(
                              backgroundColor: AppColors.primaryLight,
                              child: Icon(
                                Icons.eco_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DiagnosisResultScreen(
                            imagePath: item['image']?.toString() ?? '',
                            result: {
                              'accepted': classified,
                              'status': item['image_valid'] == false
                                  ? 'invalid_image'
                                  : classified
                                  ? 'diagnosed'
                                  : 'uncertain',
                              'code': item['rejection_code'],
                              'message': item['rejection_reason'],
                              'scan': item,
                              if (classified)
                                'diagnosis': {
                                  'class': item['predicted_disease'],
                                  'confidence': item['confidence'],
                                },
                            },
                          ),
                        ),
                      ),
                      title: Text(
                        pending
                            ? context.l10n('Analysis pending', 'تجزیہ باقی ہے')
                            : failed
                            ? context.l10n(
                                'Analysis failed — photo saved',
                                'تجزیہ ناکام — تصویر محفوظ ہے',
                              )
                            : classified
                            ? (item['predicted_disease'] == null
                                  ? context.l10n('Diagnosis', 'تشخیص')
                                  : AppStrings.diseaseName(
                                      item['predicted_disease'].toString(),
                                      isUrdu: isUrdu,
                                    ))
                            : (item['image_valid'] == false
                                  ? context.l10n(
                                      'Rejected image',
                                      'مسترد شدہ تصویر',
                                    )
                                  : context.l10n(
                                      'Uncertain result',
                                      'غیر یقینی نتیجہ',
                                    )),
                      ),
                      subtitle: Text(
                        [
                          if (classified && confidence != null)
                            '${(confidence * 100).toStringAsFixed(1)}%',
                          if (statusStr.isNotEmpty)
                            AppStrings.inferenceStatus(
                              statusStr,
                              isUrdu: isUrdu,
                            ),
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
}
