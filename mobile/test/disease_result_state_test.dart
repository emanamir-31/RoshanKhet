import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';

void main() {
  testWidgets('uncertain result shows no diagnosis, model, confidence, or advice', (
    tester,
  ) async {
    final image = File('assets/images/scan-wheat-leaf.jpg').absolute;

    await tester.pumpWidget(
      MaterialApp(
        home: DiagnosisResultScreen(
          imagePath: image.path,
          result: {
            'accepted': false,
            'status': 'UNCLASSIFIED',
            'message': "We couldn't reliably identify a wheat disease from this image.",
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

    expect(find.text('Unable to Diagnose'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.textContaining('mock-dev-v1'), findsNothing);
    expect(find.textContaining('Confidence:'), findsNothing);
    expect(find.text('Top possibilities'), findsNothing);
    expect(find.text('Fake management'), findsNothing);
    expect(find.text('Fake prevention'), findsNothing);
  });
}
