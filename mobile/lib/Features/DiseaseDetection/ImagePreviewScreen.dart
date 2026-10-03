import 'dart:io';

import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/DiseaseService.dart';
import '../../Core/Widgets/AppButton.dart';
import 'AnalyzingScreen.dart';

class ImagePreviewScreen extends StatefulWidget {
  const ImagePreviewScreen({
    super.key,
    required this.imagePath,
    required this.captureSource,
  });
  final String imagePath;
  final String captureSource;

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  List<Map<String, dynamic>> _crops = [];
  String? _cropId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCrops();
  }

  Future<void> _loadCrops() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final crops = await DiseaseService().getCrops();
      if (!mounted) return;
      setState(() {
        _crops = crops;
        _cropId = crops.isEmpty ? null : crops.first['public_id']?.toString();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: const Text('Preview'),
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
                child: Image.file(
                  File(widget.imagePath),
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not load crops: $_error',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  TextButton(onPressed: _loadCrops, child: const Text('Retry')),
                ],
              )
            else if (_crops.isEmpty)
              const Text(
                'Add a crop before requesting disease analysis.',
                style: TextStyle(color: AppColors.error),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _cropId,
                decoration: const InputDecoration(labelText: 'Crop'),
                items: _crops
                    .map(
                      (crop) => DropdownMenuItem(
                        value: crop['public_id']?.toString(),
                        child: Text(
                          crop['crop_type']?.toString() ??
                              crop['name']?.toString() ??
                              'Crop',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _cropId = value),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Retake',
                    isOutlined: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: 'Analyze Image',
                    onPressed: _cropId == null
                        ? null
                        : () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => AnalyzingScreen(
                                imagePath: widget.imagePath,
                                cropId: _cropId!,
                                captureSource: widget.captureSource,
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
