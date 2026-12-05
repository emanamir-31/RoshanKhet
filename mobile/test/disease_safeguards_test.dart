import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';
import 'package:roshan_khet/Features/DiseaseDetection/AnalyzingScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/scan_image.dart';

Uint8List photo() =>
    File('assets/images/scan-wheat-leaf.jpg').readAsBytesSync();

Map<String, dynamic> accepted(String label) => {
  'accepted': true,
  'status': 'diagnosed',
  'diagnosis': {'class': label, 'confidence': 0.91},
  'scan': {
    'inference_status': 'CLASSIFIED',
    'recommendation': {
      'management': 'Inspect affected plants',
      'prevention': 'Monitor the crop',
      'treatment': 'Verify symptoms first',
    },
  },
};

Future<void> showResult(
  WidgetTester tester,
  Map<String, dynamic> result,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: DiagnosisResultScreen(
        imagePath: 'selected.jpg',
        imageBytes: photo(),
        result: result,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('malformed API response stays on a recoverable error screen', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: '<html>error</html>',
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AnalyzingScreen(
          imagePath: 'wheat.jpg',
          imageBytes: photo(),
          captureSource: 'GALLERY',
          service: DiseaseService(dio: dio),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The analysis response could not be read. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(DiagnosisResultScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '422 invalid-image response preserves normal result flow without advice',
    (tester) async {
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 422,
                  data: {
                    ...accepted('Brown Rust'),
                    'accepted': false,
                    'status': 'invalid_image',
                    'message':
                        'This image could not be decoded. Choose another photo.',
                  },
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AnalyzingScreen(
            imagePath: 'wheat.jpg',
            imageBytes: photo(),
            captureSource: 'GALLERY',
            service: DiseaseService(dio: dio),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Invalid or Non-Wheat Image'), findsOneWidget);
      expect(
        find.text('This image could not be decoded. Choose another photo.'),
        findsOneWidget,
      );
      expect(find.text('Brown Rust'), findsNothing);
      expect(find.text('Inspect affected plants'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'accepted prediction retains guidance and always shows disclaimer',
    (tester) async {
      await showResult(tester, {
        ...accepted('Yellow Rust'),
        'message': 'A clear leading result',
      });
      expect(find.text('Yellow Rust'), findsOneWidget);
      expect(find.text('Confidence: 91.0%'), findsOneWidget);
      expect(find.textContaining('AI-generated prediction.'), findsOneWidget);
      expect(find.textContaining('not a confirmed diagnosis'), findsOneWidget);
      expect(
        find.textContaining('does not guarantee correctness'),
        findsOneWidget,
      );
      expect(find.text('Inspect affected plants'), findsOneWidget);
      expect(find.text('Monitor the crop'), findsOneWidget);
      expect(find.text('Verify symptoms first'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final reason in ['low confidence', 'insufficient margin']) {
    testWidgets('$reason preserves UNCLASSIFIED and hides diagnosis and guidance', (
      tester,
    ) async {
      await showResult(tester, {
        'accepted': false,
        'status': 'uncertain',
        'code': 'LOW_CONFIDENCE',
        'message': reason == 'low confidence'
            ? 'The model confidence is too low to classify this image reliably.'
            : 'The leading disease possibilities are too close to classify this image reliably.',
        'diagnosis': {'class': 'Brown Rust', 'confidence': 0.99},
        'debug_predictions': [
          {'name': 'Brown Rust', 'confidence': 0.99},
        ],
        'scan': {
          ...accepted('Brown Rust')['scan'] as Map,
          'inference_status': 'UNCLASSIFIED',
        },
      });
      expect(find.text('Unable to Identify Disease'), findsOneWidget);
      expect(find.text('Brown Rust'), findsNothing);
      expect(find.textContaining('Confidence:'), findsNothing);
      expect(find.text('Inspect affected plants'), findsNothing);
      expect(find.text('Try Again'), findsOneWidget);
    });
  }

  for (final flag in ['unaccepted', 'unclassified']) {
    testWidgets('contradictory $flag diagnosed payload cannot display advice', (
      tester,
    ) async {
      final data = accepted('Blast');
      if (flag == 'unaccepted') data['accepted'] = false;
      if (flag == 'unclassified') {
        (data['scan'] as Map)['inference_status'] = 'UNCLASSIFIED';
      }
      await showResult(tester, data);
      expect(find.text('Blast'), findsNothing);
      expect(find.text('Inspect affected plants'), findsNothing);
      expect(find.text('Unable to Identify Disease'), findsOneWidget);
    });
  }

  testWidgets('malformed optional result fields do not crash the screen', (
    tester,
  ) async {
    await showResult(tester, {
      ...accepted('Blast'),
      'debug_predictions': 'invalid list',
      'scan': {'recommendation': 'invalid map'},
    });
    expect(find.text('Blast'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all deployed disease names are displayed without remapping', (
    tester,
  ) async {
    for (final label in [
      'Aphid',
      'Black Rust',
      'Blast',
      'Brown Rust',
      'Common Root Rot',
      'Fusarium Head Blight',
      'Healthy',
      'Leaf Blight',
      'Mildew',
      'Mite',
      'Septoria',
      'Smut',
      'Stem fly',
      'Tan spot',
      'Yellow Rust',
    ]) {
      await showResult(tester, accepted(label));
      expect(find.text(label), findsOneWidget);
    }
  });

  test('empty and unreadable images fail before an upload', () async {
    final dio = Dio();
    var requests = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          handler.reject(DioException(requestOptions: options));
        },
      ),
    );
    final service = DiseaseService(dio: dio);
    await expectLater(
      service.analyze(
        imagePath: '',
        imageBytes: Uint8List(0),
        captureSource: 'GALLERY',
      ),
      throwsA(isA<DiseaseImageException>()),
    );
    await expectLater(
      service.analyze(
        imagePath: 'missing-test-photo.jpg',
        captureSource: 'GALLERY',
      ),
      throwsA(isA<DiseaseImageException>()),
    );
    expect(requests, 0);
  });

  testWidgets('corrupt image preview shows a fallback without crashing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ScanImage(imagePath: '', bytes: Uint8List.fromList([1, 2, 3])),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Image preview unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final status in [400, 500, 503]) {
    testWidgets(
      'HTTP $status failure is friendly and retry preserves the scan flow',
      (tester) async {
        final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
        var calls = 0;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              calls++;
              final form = options.data as FormData;
              expect(
                form.fields.any(
                  (f) => f.key == 'capture_source' && f.value == 'CAMERA',
                ),
                isTrue,
              );
              expect(form.files.single.value.filename, 'wheat.jpg');
              if (calls == 1) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response(
                      requestOptions: options,
                      statusCode: status,
                      data: status == 400
                          ? {
                              'error': {
                                'message':
                                    'The request could not be completed.',
                                'details': {
                                  'image': [
                                    'Supported image types are JPEG, PNG, and WebP.',
                                  ],
                                },
                              },
                            }
                          : status == 503
                          ? {'code': 'disease_configuration_error'}
                          : '<html>Internal traceback</html>',
                    ),
                  ),
                );
              } else {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 201,
                    data: accepted('Yellow Rust'),
                  ),
                );
              }
            },
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: AnalyzingScreen(
              imagePath: 'wheat.jpg',
              imageBytes: photo(),
              imageName: 'wheat.jpg',
              captureSource: 'CAMERA',
              service: DiseaseService(dio: dio),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);
        expect(find.textContaining('Internal traceback'), findsNothing);
        expect(find.byType(DiagnosisResultScreen), findsNothing);
        expect(
          find.text(
            status == 400
                ? 'Supported image types are JPEG, PNG, and WebP.'
                : status == 503
                ? 'The disease model is temporarily unavailable. Please try again later.'
                : 'The image could not be processed. Please try again later.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Yellow Rust'), findsOneWidget);
        expect(find.textContaining('AI-generated prediction.'), findsOneWidget);
        expect(calls, 2);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
