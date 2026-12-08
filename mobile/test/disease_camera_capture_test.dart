import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';
import 'package:roshan_khet/Core/Network/disease_image_preparation.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisHistoryScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ScanIntroScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ImagePreviewScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/scan_image.dart';

void main() {
  test(
    'history follows remaining pages instead of hiding saved scans after page one',
    () async {
      final dio = Dio();
      final pages = <int>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            final page = request.queryParameters['page'] as int;
            pages.add(page);
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  'next': page == 1 ? 'https://test.invalid/page2' : null,
                  'results': [
                    {'public_id': 'scan-$page'},
                  ],
                },
              ),
            );
          },
        ),
      );
      final rows = await DiseaseService(dio: dio).getHistory();
      expect(rows.map((row) => row['public_id']), ['scan-1', 'scan-2']);
      expect(pages, [1, 2]);
    },
  );

  testWidgets(
    'stored camera photo opens from history with its saved image URL and scan ID',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  'results': [
                    {
                      'public_id': 'saved-camera',
                      'image': 'https://test.invalid/saved.jpg',
                      'image_valid': true,
                      'inference_status': 'UNCLASSIFIED',
                      'rejection_code': 'WHEAT_VALIDATION_UNCERTAIN',
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DiagnosisHistoryScreen(service: DiseaseService(dio: dio)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Uncertain result'), findsOneWidget);
      expect(
        tester.widget<ScanImage>(find.byType(ScanImage)).imagePath,
        'https://test.invalid/saved.jpg',
      );
      await tester.tap(find.text('Uncertain result'));
      await tester.pumpAndSettle();
      expect(find.text('Wheat could not be verified'), findsOneWidget);
      expect(find.textContaining('saved-camera'), findsOneWidget);
      final result = tester.widget<DiagnosisResultScreen>(
        find.byType(DiagnosisResultScreen),
      );
      expect(result.imagePath, 'https://test.invalid/saved.jpg');
      expect(result.result['accepted'], false);
    },
  );

  testWidgets(
    'camera selection previews the exact captured frame and retains CAMERA source',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final bytes = File('assets/images/scan-wheat-leaf.jpg').readAsBytesSync();
      final pending = Completer<XFile?>();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ScanIntroScreen(
            preparePhoto: (bytes) async => prepareDiseaseImage(bytes),
            pickPhoto: (source) {
              expect(source, ImageSource.camera);
              calls++;
              return pending.future;
            },
          ),
        ),
      );
      await tester.tap(find.text('Take Photo'));
      await tester.pump();
      await tester.tap(find.byType(ElevatedButton).first);
      expect(calls, 1);
      pending.complete(
        XFile.fromData(bytes, path: 'camera.jpg', name: 'camera.jpg'),
      );
      await tester.pumpAndSettle();
      final preview = tester.widget<ImagePreviewScreen>(
        find.byType(ImagePreviewScreen),
      );
      expect(preview.captureSource, 'CAMERA');
      final prepared = prepareDiseaseImage(bytes);
      expect(preview.imageBytes, orderedEquals(prepared.bytes));
      expect(preview.imageName, prepared.name);
      expect(
        tester.widget<ScanImage>(find.byType(ScanImage)).fit,
        BoxFit.contain,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancelling the camera enables capture again without creating a scan',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ScanIntroScreen(
            pickPhoto: (_) async {
              calls++;
              return null;
            },
          ),
        ),
      );
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.byType(ImagePreviewScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'uncertain saved scan exposes its real database ID without a diagnosis',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: DiagnosisResultScreen(
            imagePath: 'assets/images/scan-wheat-leaf.jpg',
            imageBytes: File(
              'assets/images/scan-wheat-leaf.jpg',
            ).readAsBytesSync(),
            result: const {
              'status': 'uncertain',
              'accepted': false,
              'code': 'WHEAT_VALIDATION_UNCERTAIN',
              'scan': {
                'public_id': 'stored-camera-scan',
                'inference_status': 'UNCLASSIFIED',
              },
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved to scan history'), findsOneWidget);
      expect(find.textContaining('stored-camera-scan'), findsOneWidget);
      expect(find.text('View scan history'), findsOneWidget);
      expect(find.text('Wheat could not be verified'), findsOneWidget);
      expect(find.textContaining('Confidence:'), findsNothing);
    },
  );
}
