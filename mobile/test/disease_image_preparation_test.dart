import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';
import 'package:roshan_khet/Core/Network/disease_image_preparation.dart';
import 'package:roshan_khet/Core/Network/scan_capture_recovery.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ImagePreviewScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/ScanIntroScreen.dart';
import 'package:roshan_khet/Features/DiseaseDetection/DiagnosisResultScreen.dart';

void main() {
  test('server readiness completes before any photo is uploaded', () async {
    final events = <String>[];
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          events.add('upload');
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'status': 'uncertain',
                'scan': {'public_id': 'saved'},
              },
            ),
          );
        },
      ),
    );
    final service = DiseaseService(
      dio: dio,
      ensureReady: () async {
        events.add('ready');
      },
    );
    await service.analyze(
      imagePath: '',
      imageBytes: Uint8List.fromList([1, 2, 3]),
      imageName: 'photo.jpg',
      captureSource: 'CAMERA',
    );
    expect(events, ['ready', 'upload']);
  });

  test(
    'readiness failure keeps the selected photo local and makes no upload',
    () async {
      var uploads = 0;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (_, _) {
            uploads++;
          },
        ),
      );
      final service = DiseaseService(
        dio: dio,
        ensureReady: () async {
          throw StateError('cold server');
        },
      );
      await expectLater(
        service.analyze(
          imagePath: '',
          imageBytes: Uint8List.fromList([1, 2, 3]),
          imageName: 'photo.jpg',
          captureSource: 'CAMERA',
        ),
        throwsA(isA<DiseaseImageException>()),
      );
      expect(uploads, 0);
    },
  );

  test('recovery intent is restricted to the same signed-in account', () async {
    addTearDown(clearScanCapture);
    await rememberScanCapture('CAMERA', 'test-user-one');
    expect(await pendingScanCapture('test-user-one'), 'CAMERA');
    expect(await pendingScanCapture('test-user-two'), isNull);
    expect(await pendingScanCapture('test-user-one'), isNull);
  });

  testWidgets(
    'interrupted Android camera result returns to preview through the same preparation path',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final original = File(
        'assets/images/scan-wheat-leaf.jpg',
      ).readAsBytesSync();
      await tester.pumpWidget(
        MaterialApp(
          home: ScanIntroScreen(
            preparePhoto: (bytes) async => prepareDiseaseImage(bytes),
            recoverPhoto: () async => (
              photo: XFile.fromData(original, path: 'recovered-camera.jpg'),
              source: ImageSource.camera,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final preview = tester.widget<ImagePreviewScreen>(
        find.byType(ImagePreviewScreen),
      );
      expect(preview.captureSource, 'CAMERA');
      expect(
        preview.imageBytes,
        orderedEquals(prepareDiseaseImage(original).bytes),
      );
    },
  );

  test(
    'camera and gallery copies of the same image prepare identical JPEG bytes',
    () {
      final original = File(
        'assets/images/scan-wheat-leaf.jpg',
      ).readAsBytesSync();
      final camera = prepareDiseaseImage(original);
      final gallery = prepareDiseaseImage(Uint8List.fromList(original));
      expect(camera.bytes, orderedEquals(gallery.bytes));
      expect(camera.name, gallery.name);
      expect(img.decodeJpg(camera.bytes), isNotNull);
    },
  );

  test(
    'camera EXIF rotation is baked once and private metadata is stripped',
    () {
      final landscape = img.Image(width: 80, height: 40);
      img.fill(landscape, color: img.ColorRgb8(20, 150, 50));
      landscape.exif.imageIfd.orientation = 6;
      landscape.exif.imageIfd.imageDescription = 'private camera metadata';
      final prepared = prepareDiseaseImage(img.encodeJpg(landscape));
      final upright = img.decodeJpg(prepared.bytes)!;
      expect(upright.width, 40);
      expect(upright.height, 80);
      expect(upright.exif.imageIfd.hasOrientation, isFalse);
      expect(upright.exif.imageIfd.imageDescription, isNull);
    },
  );

  test(
    'large native photos preserve aspect ratio within the upload size bound',
    () {
      final large = img.Image(width: 2400, height: 1800);
      img.fill(large, color: img.ColorRgb8(40, 170, 60));
      final prepared = prepareDiseaseImage(img.encodeJpg(large));
      final resized = img.decodeJpg(prepared.bytes)!;
      expect([resized.width, resized.height], [1600, 1200]);
      expect(prepared.bytes.length, lessThanOrEqualTo(5 * 1024 * 1024));
    },
  );

  for (final source in [ImageSource.camera, ImageSource.gallery]) {
    testWidgets(
      '${source.name} button reaches preview, uploads prepared pixels and opens the saved diagnosis',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final original = File(
          'assets/images/scan-wheat-leaf.jpg',
        ).readAsBytesSync();
        final prepared = prepareDiseaseImage(original);
        final dio = Dio();
        var uploads = 0;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) async {
              uploads++;
              final body = request.data as FormData;
              expect(
                Map.fromEntries(body.fields)['capture_source'],
                source == ImageSource.camera ? 'CAMERA' : 'GALLERY',
              );
              final file = body.files.single.value;
              expect(file.filename, prepared.name);
              final uploaded = await file.finalize().fold<List<int>>(
                [],
                (a, b) => a..addAll(b),
              );
              expect(uploaded, orderedEquals(prepared.bytes));
              handler.resolve(
                Response(
                  requestOptions: request,
                  statusCode: 201,
                  data: {
                    'status': 'diagnosed',
                    'accepted': true,
                    'upload_sha256': sha256.convert(uploaded).toString(),
                    'diagnosis': {'class': 'Yellow Rust', 'confidence': 0.9},
                    'scan': {
                      'public_id': 'saved-${source.name}',
                      'inference_status': 'CLASSIFIED',
                    },
                  },
                ),
              );
            },
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: ScanIntroScreen(
              service: DiseaseService(dio: dio),
              preparePhoto: (bytes) async => prepareDiseaseImage(bytes),
              pickPhoto: (selected) async {
                expect(selected, source);
                return XFile.fromData(
                  original,
                  path: source == ImageSource.camera
                      ? 'native-camera.tmp'
                      : 'gallery.jpg',
                );
              },
            ),
          ),
        );
        await tester.tap(
          find.text(
            source == ImageSource.camera ? 'Take Photo' : 'Upload from Gallery',
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Analyze Image'));
        await tester.pumpAndSettle();
        expect(uploads, 1);
        expect(find.byType(DiagnosisResultScreen), findsOneWidget);
        expect(find.text('Yellow Rust'), findsOneWidget);
        expect(find.textContaining('saved-${source.name}'), findsOneWidget);
      },
    );
  }

  test('service refuses a result tied to different upload bytes', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'status': 'uncertain',
                'scan': {},
                'upload_sha256': 'wrong-upload',
              },
            ),
          );
        },
      ),
    );
    await expectLater(
      DiseaseService(dio: dio).analyze(
        imagePath: '',
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imageName: 'photo.jpg',
        captureSource: 'CAMERA',
      ),
      throwsFormatException,
    );
  });

  test(
    'saved server failures remain visible as saved results rather than disappearing',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.reject(
              DioException(
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 503,
                  data: {
                    'status': 'ERROR',
                    'accepted': false,
                    'scan': {
                      'public_id': 'retained',
                      'rejection_code': 'ANALYSIS_FAILED',
                    },
                  },
                ),
              ),
            );
          },
        ),
      );
      final result = await DiseaseService(dio: dio).analyze(
        imagePath: '',
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imageName: 'photo.jpg',
        captureSource: 'CAMERA',
      );
      expect(result['scan']['public_id'], 'retained');
      expect(result['accepted'], false);
    },
  );
}
