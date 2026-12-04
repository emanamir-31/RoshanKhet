import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';

void main() {
  test(
    'disease service analyzes without crop and preserves optional crop support',
    () async {
      final calls = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            dynamic data;
            if (options.path == 'disease-detection/history/') {
              data = {
                'results': [
                  {'public_id': 'scan-1', 'inference_status': 'UNCLASSIFIED'},
                ],
              };
            } else {
              data = {
                'accepted': false,
                'status': 'uncertain',
                'diagnosis': null,
                'scan': {'public_id': 'scan-1'},
              };
            }
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: data),
            );
          },
        ),
      );
      final service = DiseaseService(dio: dio);
      final file = File(
        '${Directory.systemTemp.path}/roshan-khet-disease-test.jpg',
      );
      await file.writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });

      final result = await service.analyze(
        imagePath: file.path,
        captureSource: 'GALLERY',
      );
      expect(result['status'], 'uncertain');
      await service.analyze(
        imagePath: file.path,
        cropId: 'crop-1',
        captureSource: 'CAMERA',
      );
      expect((await service.getHistory()).single['public_id'], 'scan-1');

      final requests = calls
          .where((call) => call.path == 'disease-detection/analyze/')
          .toList();
      expect(requests, hasLength(2));
      final form = requests.first.data as FormData;
      expect(requests.first.method, 'POST');
      expect(form.fields.any((field) => field.key == 'crop'), isFalse);
      expect(
        form.fields.any(
          (field) => field.key == 'capture_source' && field.value == 'GALLERY',
        ),
        isTrue,
      );
      expect(form.files.single.key, 'image');
      expect(form.files.single.value.filename, 'roshan-khet-disease-test.jpg');
      final associatedForm = requests.last.data as FormData;
      expect(
        associatedForm.fields.any(
          (field) => field.key == 'crop' && field.value == 'crop-1',
        ),
        isTrue,
      );
    },
  );

  for (final confidence in <num>[1, 0.875]) {
    test('disease service accepts numeric confidence $confidence', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'accepted': true,
                  'status': 'diagnosed',
                  'diagnosis': {'class': 'Blast', 'confidence': 0.91},
                  'scan': {
                    'predicted_disease': 'Blast',
                    'confidence': confidence,
                    'recommendation': null,
                  },
                },
              ),
            );
          },
        ),
      );
      final file = File(
        '${Directory.systemTemp.path}/roshan-khet-confidence-$confidence.jpg',
      );
      await file.writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });
      final result = await DiseaseService(
        dio: dio,
      ).analyze(imagePath: file.path, captureSource: 'GALLERY');
      expect((result['scan'] as Map)['confidence'], confidence);
      expect((result['scan'] as Map)['recommendation'], isNull);
    });
  }
}
