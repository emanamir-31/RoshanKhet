import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'scan_image.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Widgets/AppButton.dart';
import 'AnalyzingScreen.dart';

class ImagePreviewScreen extends StatelessWidget {
  const ImagePreviewScreen({
    super.key,
    required this.imagePath,
    this.imageBytes,
    this.imageName,
    required this.captureSource,
  });
  final String imagePath;
  final Uint8List? imageBytes;
  final String? imageName;
  final String captureSource;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: Text(context.l10n('Preview', 'پیش منظر')),
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ScanImage(
                  imagePath: imagePath,
                  bytes: imageBytes,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n(
                'Your photo is sent to Google Gemini to check whether it shows wheat before disease analysis.',
                'بیماری کی تشخیص سے پہلے یہ تصدیق کرنے کے لیے کہ تصویر گندم کی ہے، آپ کی تصویر Google Gemini کو بھیجی جاتی ہے۔',
              ),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: context.l10n('Retake', 'دوبارہ تصویر لیں'),
                    isOutlined: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: context.l10n('Analyze Image', 'تصویر کا تجزیہ کریں'),
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => AnalyzingScreen(
                          imagePath: imagePath,
                          imageBytes: imageBytes,
                          imageName: imageName,
                          captureSource: captureSource,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
