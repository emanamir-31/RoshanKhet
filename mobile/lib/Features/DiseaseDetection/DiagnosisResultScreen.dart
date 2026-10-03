import 'dart:io';

import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppCard.dart';

class DiagnosisResultScreen extends StatelessWidget {
  const DiagnosisResultScreen({
    super.key,
    required this.imagePath,
    required this.result,
  });
  final String imagePath;
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final scan = Map<String, dynamic>.from(result['scan'] as Map? ?? const {});
    final accepted = result['accepted'] == true;
    final uncertain =
        result['status'] == 'uncertain' ||
        scan['inference_status'] == 'UNCERTAIN';
    final recommendation = Map<String, dynamic>.from(
      scan['recommendation'] as Map? ?? const {},
    );
    final alternatives =
        (result['top3'] ?? scan['alternatives'] ?? const []) as List;
    final confidence = double.tryParse(scan['confidence']?.toString() ?? '');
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
                child: Image.file(
                  File(imagePath),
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
                      uncertain
                          ? 'Expert confirmation recommended'
                          : (scan['predicted_disease']?.toString() ??
                                'Analysis result'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result['message']?.toString() ??
                          (accepted
                              ? 'The result met the validated class confidence threshold.'
                              : 'The model could not confirm one class.'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (confidence != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Confidence: ${(confidence * 100).toStringAsFixed(1)}%',
                        ),
                      ),
                    if (scan['model_version'] != null)
                      Text(
                        'Model: ${scan['model_version']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (alternatives.isNotEmpty) ...[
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
                        final value = Map<String, dynamic>.from(item as Map);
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
              if (recommendation.isNotEmpty) ...[
                const SizedBox(height: 14),
                _section('Management', recommendation['management']),
                _section('Prevention', recommendation['prevention']),
                _section('Treatment guidance', recommendation['treatment']),
              ],
              const SizedBox(height: 18),
              AppButton(
                label: uncertain ? 'Done - seek expert advice' : 'Done',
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
