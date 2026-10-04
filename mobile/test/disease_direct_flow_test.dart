import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ImagePreviewScreen.dart';

void main() {
  testWidgets(
    'image preview analyzes directly without loading or selecting a crop',
    (tester) async {
      final requests = <RequestOptions>[];
      ApiClient().dio.interceptors.clear();
      ApiClient().dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'accepted': true,
                  'scan': {
                    'predicted_disease': 'Leaf Rust',
                    'inference_status': 'ACCEPTED',
                  },
                },
              ),
            );
          },
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ImagePreviewScreen(
            imagePath: File('assets/images/scan-wheat-leaf.jpg').absolute.path,
            captureSource: 'GALLERY',
          ),
        ),
      );

      expect(
        find.text('Add a crop before requesting disease analysis.'),
        findsNothing,
      );
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('Analyze Image'), findsOneWidget);
      await tester.tap(find.text('Analyze Image'));
      await tester.pump();
      await tester.runAsync(() async {
        for (var i = 0; i < 100 && requests.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      for (var i = 0; i < 20 && find.text('Diagnosis Result').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(requests, hasLength(1));
      expect(requests.single.path, 'disease-detection/analyze/');
      final form = requests.single.data as FormData;
      expect(form.fields.any((field) => field.key == 'crop'), isFalse);
      expect(
        form.fields.any(
          (field) => field.key == 'capture_source' && field.value == 'GALLERY',
        ),
        isTrue,
      );
      expect(form.files.single.key, 'image');
      expect(find.text('Diagnosis Result'), findsOneWidget);
    },
  );
}
