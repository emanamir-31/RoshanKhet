import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../Core/Validation/input_validators.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/DiseaseService.dart';
import 'DiagnosisResultScreen.dart';

class AnalyzingScreen extends StatefulWidget {
  const AnalyzingScreen({
    super.key,
    required this.imagePath,
    this.imageBytes,
    this.imageName,
    required this.captureSource,
    this.service,
  });
  final String imagePath;
  final Uint8List? imageBytes;
  final String? imageName;
  final String captureSource;
  final DiseaseService? service;

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  bool _loading = true;
  String? _error;

  String _messageFromResponse(dynamic data, String? fallback) {
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) return message;
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) return detail;
      final nested = data['error'];
      if (nested is Map) {
        final nestedMessage = nested['message'];
        if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
          return nestedMessage;
        }
      } else if (nested is String && nested.trim().isNotEmpty) {
        return nested;
      }
    }
    return fallback ?? 'Analysis failed. Please try again.';
  }

  String _messageForDioError(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    if (status == 401) return 'Your session has expired. Please sign in again.';
    if (status == 400) return InputValidators.apiError(error);
    if (status == 422) {
      return _messageFromResponse(
        data,
        'This image could not be analyzed. Please choose a clear wheat image.',
      );
    }
    if (status == 503 &&
        data is Map &&
        data['code'] == 'disease_configuration_error') {
      return 'The disease model is temporarily unavailable. Please try again later.';
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'RoshanKhet server is unavailable. Check your connection and try again.';
    }
    if (status != null && status >= 500) {
      return 'The image could not be processed. Please try again later.';
    }
    return _messageFromResponse(
      data,
      'The server could not complete the analysis. Please try again.',
    );
  }

  @override
  void initState() {
    super.initState();
    _analyze();
  }

  Future<void> _analyze() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await (widget.service ?? DiseaseService()).analyze(
        imagePath: widget.imagePath,
        imageBytes: widget.imageBytes,
        imageName: widget.imageName,
        captureSource: widget.captureSource,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DiagnosisResultScreen(
            imagePath: widget.imagePath,
            imageBytes: widget.imageBytes,
            imageName: widget.imageName,
            result: result,
          ),
        ),
      );
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Disease request failed: status=${error.response?.statusCode} body=${error.response?.data} error=$error',
        );
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _messageForDioError(error);
      });
    } on DiseaseImageException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'The analysis response could not be read. Please try again.';
      });
    } catch (error) {
      if (kDebugMode) debugPrint('Disease response parsing failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = InputValidators.apiError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.primary,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_loading) ...[
              const SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Analyzing wheat image...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else ...[
              const Icon(Icons.error_outline, color: Colors.white, size: 56),
              const SizedBox(height: 16),
              Text(
                _error ?? 'Analysis failed.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _analyze, child: const Text('Retry')),
            ],
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
