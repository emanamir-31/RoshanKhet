import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'scan_image.dart';
import 'DiagnosisHistoryScreen.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppCard.dart';

class DiagnosisResultScreen extends StatelessWidget {
  const DiagnosisResultScreen({
    super.key,
    required this.imagePath,
    this.imageBytes,
    this.imageName,
    required this.result,
  });
  final String imagePath;
  final Uint8List? imageBytes;
  final String? imageName;
  final Map<String, dynamic> result;

  Map<String, dynamic> _map(dynamic value) => value is Map
      ? Map<String, dynamic>.fromEntries(
          value.entries
              .where((entry) => entry.key is String)
              .map((entry) => MapEntry(entry.key as String, entry.value)),
        )
      : {};

  @override
  Widget build(BuildContext context) {
    final scan = _map(result['scan']);
    final status = result['status']?.toString().toLowerCase();
    // Uppercase legacy values remain readable for old cached/API fixtures, but
    // a disease name is sourced only from the accepted diagnosis object.
    final invalidImage = status == 'invalid_image';
    final processing = scan['rejection_code'] == 'ANALYSIS_PROCESSING';
    final processingFailed =
        scan['rejection_code'] == 'ANALYSIS_FAILED' || status == 'error';
    final verificationUnavailable =
        result['code'] == 'WHEAT_VALIDATION_UNAVAILABLE';
    final verificationUncertain =
        result['code'] == 'WHEAT_VALIDATION_UNCERTAIN';
    final diagnosis = _map(result['diagnosis']);
    final diagnosisName =
        diagnosis['class']?.toString() ??
        (status == 'classified' && result['accepted'] == true
            ? scan['predicted_disease']?.toString()
            : null);
    final diagnosed =
        (status == 'diagnosed' || status == 'classified') &&
        result['accepted'] == true &&
        scan['inference_status'] != 'UNCLASSIFIED' &&
        diagnosisName != null &&
        diagnosisName.trim().isNotEmpty;
    final uncertain = !diagnosed && !invalidImage;
    final recommendation = _map(scan['recommendation']);
    final rawAlternatives = result['debug_predictions'];
    final alternatives = rawAlternatives is List
        ? rawAlternatives.whereType<Map>().toList()
        : const <Map>[];
    final confidence = double.tryParse(
      (diagnosis['confidence'] ?? result['confidence'])?.toString() ?? '',
    );
    final isUrdu = context.isUrdu;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Diagnosis Result', 'تشخیص کا نتیجہ')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ScanImage(
                  imagePath: imagePath,
                  bytes: imageBytes,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      processing
                          ? context.l10n(
                              'Photo saved — analysis pending',
                              'تصویر محفوظ — تجزیہ باقی ہے',
                            )
                          : processingFailed
                          ? context.l10n(
                              'Photo saved — analysis failed',
                              'تصویر محفوظ — تجزیہ ناکام ہوا',
                            )
                          : invalidImage
                          ? context.l10n(
                              'Invalid or Non-Wheat Image',
                              'غلط یا غیر گندم کی تصویر',
                            )
                          : verificationUnavailable
                          ? context.l10n(
                              'Wheat verification unavailable',
                              'گندم کی تصدیق دستیاب نہیں',
                            )
                          : verificationUncertain
                          ? context.l10n(
                              'Wheat could not be verified',
                              'گندم کی تصدیق نہیں ہو سکی',
                            )
                          : uncertain
                          ? context.l10n(
                              'Unable to Identify Disease',
                              'بیماری کی شناخت نہیں ہو سکی',
                            )
                          : (diagnosisName == null
                                ? context.l10n(
                                    'Diagnosis unavailable',
                                    'تشخیص دستیاب نہیں',
                                  )
                                : AppStrings.diseaseName(
                                    diagnosisName,
                                    isUrdu: isUrdu,
                                  )),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      diagnosed
                          ? context.l10n(
                              'AI-generated prediction. This result may be inaccurate and is not a confirmed diagnosis. Verify symptoms before making treatment decisions.',
                              'مصنوعی ذہانت کا اندازہ۔ یہ نتیجہ حتمی تشخیص نہیں ہے اور غلط بھی ہو سکتا ہے۔ علاج سے پہلے علامات کی تصدیق ضرور کریں۔',
                            )
                          : (result['message']?.toString() ??
                                (verificationUnavailable
                                    ? context.l10n(
                                        'Wheat verification is currently unavailable. A diagnosis cannot be provided until this service is available.',
                                        'گندم کی تصدیق اس وقت دستیاب نہیں ہے۔ جب تک یہ سروس دستیاب نہ ہو تشخیص فراہم نہیں کی جا سکتی۔',
                                      )
                                    : invalidImage
                                    ? context.l10n(
                                        "This image doesn't appear suitable for wheat disease detection. Please take a clear photo of the wheat plant or affected leaf.",
                                        'یہ تصویر گندم کی بیماری کی شناخت کے لیے موزوں نہیں لگتی۔ براہ کرم گندم کے پودے یا متاثرہ پتے کی صاف تصویر لیں۔',
                                      )
                                    : context.l10n(
                                        "We couldn't confidently identify the wheat condition. Please take another clear close-up photo of the affected area.",
                                        'ہم گندم کی حالت کی یقینی شناخت نہیں کر سکے۔ براہ کرم متاثرہ حصے کی ایک اور صاف اور قریبی تصویر لیں۔',
                                      ))),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (uncertain &&
                        !verificationUnavailable &&
                        !processing &&
                        !processingFailed)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.l10n(
                            'Take another clear photo of the affected wheat area.',
                            'گندم کے متاثرہ حصے کی ایک اور صاف تصویر لیں۔',
                          ),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (diagnosed &&
                        confidence != null &&
                        confidence.isFinite &&
                        confidence >= 0 &&
                        confidence <= 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.l10n(
                            'Confidence: ${(confidence * 100).toStringAsFixed(1)}%',
                            'اعتماد: ${(confidence * 100).toStringAsFixed(1)}%',
                          ),
                        ),
                      ),
                    if (diagnosed)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          context.l10n(
                            'A high confidence score does not guarantee correctness.',
                            'اعتماد کا زیادہ فیصد درستگی کی ضمانت نہیں دیتا۔',
                          ),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (diagnosed && alternatives.isNotEmpty) ...[
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n('Top possibilities', 'ممکنہ امکانات'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...alternatives.map((item) {
                        final value = _map(item);
                        final score =
                            double.tryParse(
                              value['confidence']?.toString() ?? '',
                            ) ??
                            0;
                        final rawName = (value['name'] ?? value['class'])
                            ?.toString();
                        return Text(
                          '${AppStrings.diseaseName(rawName, isUrdu: isUrdu)}: ${(score * 100).toStringAsFixed(1)}%',
                        );
                      }),
                    ],
                  ),
                ),
              ],
              if (diagnosed && recommendation.isNotEmpty) ...[
                const SizedBox(height: 14),
                _section(
                  context,
                  context.l10n('Management', 'بندوبست / انتظام'),
                  recommendation['management'],
                ),
                _section(
                  context,
                  context.l10n('Prevention', 'بچاؤ / احتیاط'),
                  recommendation['prevention'],
                ),
                _section(
                  context,
                  context.l10n('Treatment guidance', 'علاج کی رہنمائی'),
                  recommendation['treatment'],
                ),
              ],
              const SizedBox(height: 18),
              if (scan['public_id'] != null) ...[
                SelectableText(
                  context.l10n(
                    'Saved to scan history · ID: ${scan['public_id']}',
                    'اسکین کی تاریخ میں محفوظ · شناخت: ${scan['public_id']}',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.history),
                  label: Text(
                    context.l10n('View scan history', 'اسکین کی تاریخ دیکھیں'),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DiagnosisHistoryScreen(),
                    ),
                  ),
                ),
              ],
              AppButton(
                label: diagnosed || verificationUnavailable
                    ? context.l10n('Done', 'مکمل')
                    : context.l10n('Try Again', 'دوبارہ کوشش کریں'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, dynamic body) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            body?.toString() ??
                context.l10n(
                  'No guidance available.',
                  'کوئی رہنمائی دستیاب نہیں ہے۔',
                ),
          ),
        ],
      ),
    ),
  );
}
