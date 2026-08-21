import 'dart:io';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppCard.dart';

enum DiagnosisResultType { normal, lowConfidence, invalidImage }

class DiagnosisResultScreen extends StatelessWidget {
  final String imagePath;
  final DiagnosisResultType resultType;

  const DiagnosisResultScreen({super.key, required this.imagePath, required this.resultType});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Diagnosis Result')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(File(imagePath), height: 200, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 20),
              _buildContent(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (resultType) {
      case DiagnosisResultType.normal:
        return _NormalResult();
      case DiagnosisResultType.lowConfidence:
        return _StateMessage(
          icon: Icons.help_outline,
          color: AppColors.warning,
          title: 'Low Confidence Result',
          message: 'We could not confidently identify the condition. Try taking another photo in better lighting, closer to the leaf.',
          buttonLabel: 'Retake Photo',
        );
      case DiagnosisResultType.invalidImage:
        return _StateMessage(
          icon: Icons.image_not_supported_outlined,
          color: AppColors.error,
          title: 'Invalid Image',
          message: 'This image does not appear to contain a clear wheat plant. Please upload a photo of a wheat leaf.',
          buttonLabel: 'Try Again',
        );
    }
  }
}

class _NormalResult extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Leaf Rust', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  _ConfidenceBadge(percent: 91),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
                  SizedBox(width: 6),
                  Text('Severity: Moderate', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _infoSection('About the Disease',
            'Leaf rust is a fungal disease that appears as orange-brown pustules on wheat leaves, reducing photosynthesis and yield if untreated.'),
        _infoSection('Recommended Treatment',
            'Apply a fungicide containing propiconazole or tebuconazole. Spray early morning or evening for best absorption.'),
        _infoSection('Prevention Tips',
            'Use rust-resistant wheat varieties, avoid excess nitrogen fertilizer, and maintain proper field spacing for airflow.'),
        _infoSection('When to Consult an Expert',
            'If symptoms spread rapidly across more than 30% of the field despite treatment, contact your local agriculture extension office.'),
        const SizedBox(height: 8),
        AppButton(label: 'Save to History', onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }

  Widget _infoSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  final int percent;
  const _ConfidenceBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.success.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text('$percent% Confidence',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success)),
    );
  }
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String buttonLabel;

  const _StateMessage({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.buttonLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: color),
        ),
        const SizedBox(height: 20),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 28),
        AppButton(label: buttonLabel, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}