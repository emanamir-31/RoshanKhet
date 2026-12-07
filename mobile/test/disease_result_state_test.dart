import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';

void main() {
  testWidgets('ambiguous crop is shown as unverified wheat, not a non-wheat rejection', (tester) async {
    final image = File('assets/images/scan-wheat-leaf.jpg').absolute;
    await tester.pumpWidget(MaterialApp(home: DiagnosisResultScreen(
      imagePath: image.path,
      result: {
        'accepted': false,
        'status': 'uncertain',
        'code': 'WHEAT_VALIDATION_UNCERTAIN',
        'diagnosis': null,
        'message': 'Upload the original image or include the head, leaves and stem.',
        'scan': {'inference_status': 'UNCLASSIFIED', 'confidence': null},
      },
    )));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Wheat could not be verified'), findsOneWidget);
    expect(find.text('Invalid or Non-Wheat Image'), findsNothing);
    expect(find.textContaining('Confidence:'), findsNothing);
  });

  testWidgets(
    'uncertain result shows no diagnosis, model, confidence, or advice',
    (tester) async {
      final image = File('assets/images/scan-wheat-leaf.jpg').absolute;

      await tester.pumpWidget(
        MaterialApp(
          home: DiagnosisResultScreen(
            imagePath: image.path,
            result: {
              'accepted': false,
              'status': 'uncertain',
              'diagnosis': null,
              'message':
                  "We couldn't reliably identify a wheat disease from this image.",
              'top3': [
                {'name': 'Brown Rust', 'confidence': 0.99},
              ],
              'scan': {
                'predicted_disease': 'Brown Rust',
                'confidence': 0.99,
                'model_version': 'mock-dev-v1',
                'recommendation': {
                  'management': 'Fake management',
                  'prevention': 'Fake prevention',
                },
              },
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Unable to Identify Disease'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.textContaining('mock-dev-v1'), findsNothing);
      expect(find.textContaining('Confidence:'), findsNothing);
      expect(find.text('Top possibilities'), findsNothing);
      expect(find.text('Fake management'), findsNothing);
      expect(find.text('Fake prevention'), findsNothing);
    },
  );

  testWidgets('diagnosed result displays only accepted diagnosis', (
    tester,
  ) async {
    final image = File('assets/images/scan-wheat-leaf.jpg').absolute;
    await tester.pumpWidget(
      MaterialApp(
        home: DiagnosisResultScreen(
          imagePath: image.path,
          result: {
            'accepted': true,
            'status': 'diagnosed',
            'diagnosis': {'class': 'Brown Rust', 'confidence': 0.94},
            'confidence': 0.94,
            'scan': {
              'predicted_disease': 'Aphid',
              'confidence': 0.36,
              'recommendation': {},
            },
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Brown Rust'), findsOneWidget);
    expect(find.text('Confidence: 94.0%'), findsOneWidget);
    expect(find.text('Aphid'), findsNothing);
  });

  testWidgets('invalid image never displays raw model prediction', (
    tester,
  ) async {
    final image = File('assets/images/scan-wheat-leaf.jpg').absolute;
    await tester.pumpWidget(
      MaterialApp(
        home: DiagnosisResultScreen(
          imagePath: image.path,
          result: {
            'accepted': false,
            'status': 'invalid_image',
            'diagnosis': null,
            'confidence': null,
            'message':
                "This image doesn't appear suitable for wheat disease detection.",
            'debug_predictions': [
              {'name': 'Common Root Rot', 'confidence': 0.52},
            ],
            'scan': {
              'predicted_disease': 'Common Root Rot',
              'confidence': 0.52,
            },
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Invalid or Non-Wheat Image'), findsOneWidget);
    expect(find.text('Common Root Rot'), findsNothing);
    expect(find.textContaining('Confidence:'), findsNothing);
  });
}
