import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import 'DiagnosisResultScreen.dart';

class AnalyzingScreen extends StatefulWidget {
  final String imagePath;
  const AnalyzingScreen({super.key, required this.imagePath});

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      // Mock: random result type for testing all 3 states
      final rand = Random().nextInt(3);
      final resultType = rand == 0
          ? DiagnosisResultType.normal
          : rand == 1
          ? DiagnosisResultType.lowConfidence
          : DiagnosisResultType.invalidImage;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DiagnosisResultScreen(imagePath: widget.imagePath, resultType: resultType),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 60, height: 60,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
            ),
            const SizedBox(height: 24),
            const Text('Analyzing wheat image...',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('This may take a few seconds',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 32),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}