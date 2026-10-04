import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';

void main() {
  testWidgets(
    'successful disease response opens result instead of generic error',
    (tester) async {
      final imageFile = File('assets/images/scan-wheat-leaf.jpg').absolute;

      await tester.pumpWidget(
        MaterialApp(
          home: DiagnosisResultScreen(
            imagePath: imageFile.path,
            result: {
              'accepted': true,
              'status': 'diagnosed',
              'diagnosis': {'class': 'Blast', 'confidence': 0.91},
              'confidence': 0.91,
              'scan': {
                'predicted_disease': 'Blast',
                'confidence': 0.9103,
                'inference_status': 'CLASSIFIED',
                'recommendation': null,
              },
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Diagnosis Result'), findsOneWidget);
      expect(find.text('Blast'), findsOneWidget);
      expect(find.text('Confidence: 91.0%'), findsOneWidget);
      expect(
        find.text(
          "We couldn't identify this result correctly. Please try again.",
        ),
        findsNothing,
      );
    },
  );
}
