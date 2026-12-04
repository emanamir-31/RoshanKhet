import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ImagePreviewScreen.dart';

Uint8List imageBytes() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);

void main() {
  test(
    'blob upload uses selected bytes and preserves the original filename',
    () async {
      final bytes = imageBytes();
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final body = options.data as FormData;
            final upload = body.files.single.value;
            expect(upload.filename, 'wheat.png');
            final uploaded = await upload.finalize().fold<List<int>>(
              <int>[],
              (all, chunk) => all..addAll(chunk),
            );
            expect(uploaded, orderedEquals(bytes));
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'status': 'uncertain',
                  'accepted': false,
                  'scan': {'confidence': null},
                },
              ),
            );
          },
        ),
      );
      await DiseaseService(dio: dio).analyze(
        imagePath: 'blob:http://localhost/selected-wheat',
        imageBytes: bytes,
        imageName: 'wheat.png',
        captureSource: 'GALLERY',
      );
    },
  );

  testWidgets('preview renders selected bytes without reading a local file', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ImagePreviewScreen(
          imagePath: 'blob:http://localhost/selected-wheat',
          imageBytes: imageBytes(),
          imageName: 'wheat.png',
          captureSource: 'GALLERY',
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'missing wheat verification hides diagnosis and does not request a retake',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DiagnosisResultScreen(
            imagePath: 'blob:http://localhost/selected-wheat',
            imageBytes: imageBytes(),
            result: {
              'accepted': false,
              'status': 'uncertain',
              'code': 'WHEAT_VALIDATION_UNAVAILABLE',
              'diagnosis': null,
              'message': 'Wheat verification is currently unavailable.',
              'debug_predictions': [
                {'name': 'Brown Rust', 'confidence': 0.99},
              ],
              'scan': {
                'predicted_disease': 'Brown Rust',
                'recommendation': {'management': 'Do not display'},
              },
            },
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Wheat verification unavailable'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Try Again'), findsNothing);
      expect(find.textContaining('Brown Rust'), findsNothing);
      expect(find.textContaining('Do not display'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
