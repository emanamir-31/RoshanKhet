import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/DiseaseService.dart';

void main() {
  test(
    'disease service maps crop, multipart analyze, and paginated history contracts',
    () async {
      final calls = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            dynamic data;
            if (options.path == 'crops/') {
              data = {
                'results': [
                  {'public_id': 'crop-1', 'crop_type': 'Wheat'},
                ],
              };
            } else if (options.path == 'disease-detection/history/') {
              data = {
                'results': [
                  {'public_id': 'scan-1', 'inference_status': 'UNCERTAIN'},
                ],
              };
            } else {
              data = {
                'accepted': false,
                'status': 'uncertain',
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

      expect((await service.getCrops()).single['public_id'], 'crop-1');
      final result = await service.analyze(
        imagePath: file.path,
        cropId: 'crop-1',
        captureSource: 'GALLERY',
      );
      expect(result['status'], 'uncertain');
      expect((await service.getHistory()).single['public_id'], 'scan-1');

      final request = calls.singleWhere(
        (call) => call.path == 'disease-detection/analyze/',
      );
      expect(request.method, 'POST');
      final form = request.data as FormData;
      expect(
        form.fields.any(
          (field) => field.key == 'crop' && field.value == 'crop-1',
        ),
        isTrue,
      );
      expect(
        form.fields.any(
          (field) => field.key == 'capture_source' && field.value == 'GALLERY',
        ),
        isTrue,
      );
      expect(form.files.single.key, 'image');
    },
  );
}
