import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'scan_image.dart';

import '../../Core/Constants/AppColors.dart';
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
    final verificationUnavailable =
        result['code'] == 'WHEAT_VALIDATION_UNAVAILABLE';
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Diagnosis Result'),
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
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invalidImage
                          ? 'Invalid or Non-Wheat Image'
                          : verificationUnavailable
                          ? 'Wheat verification unavailable'
                          : uncertain
                          ? 'Unable to Identify Disease'
                          : (diagnosisName ?? 'Diagnosis unavailable'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      diagnosed
                          ? 'AI-generated prediction. This result may be inaccurate and is not a confirmed diagnosis. Verify symptoms before making treatment decisions.'
                          : result['message']?.toString() ??
                                (verificationUnavailable
                                    ? 'Wheat verification is currently unavailable. A diagnosis cannot be provided until this service is available.'
                                    : invalidImage
                                    ? "This image doesn't appear suitable for wheat disease detection. Please take a clear photo of the wheat plant or affected leaf."
                                    : "We couldn't confidently identify the wheat condition. Please take another clear close-up photo of the affected area."),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (uncertain && !verificationUnavailable)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Take another clear photo of the affected wheat area.',
                          style: TextStyle(color: AppColors.textSecondary),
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
                          'Confidence: ${(confidence * 100).toStringAsFixed(1)}%',
                        ),
                      ),
                    if (diagnosed)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'A high confidence score does not guarantee correctness.',
                          style: TextStyle(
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
                      const Text(
                        'Top possibilities',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...alternatives.map((item) {
                        final value = _map(item);
                        final score =
                            double.tryParse(
                              value['confidence']?.toString() ?? '',
                            ) ??
                            0;
                        return Text(
                          '${value['name'] ?? value['class']}: ${(score * 100).toStringAsFixed(1)}%',
                        );
                      }),
                    ],
                  ),
                ),
              ],
              if (diagnosed && recommendation.isNotEmpty) ...[
                const SizedBox(height: 14),
                _section('Management', recommendation['management']),
                _section('Prevention', recommendation['prevention']),
                _section('Treatment guidance', recommendation['treatment']),
              ],
              const SizedBox(height: 18),
              AppButton(
                label: diagnosed || verificationUnavailable
                    ? 'Done'
                    : 'Try Again',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, dynamic body) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(body?.toString() ?? 'No guidance available.'),
        ],
      ),
    ),
  );
}
