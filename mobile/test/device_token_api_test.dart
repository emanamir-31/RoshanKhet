import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/DeviceTokenService.dart';

void main() {
  test(
    'device token API sends only token and platform for current user',
    () async {
      final calls = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: options.method == 'POST' ? 201 : 204,
                data: options.method == 'POST'
                    ? {'public_id': 'device-1'}
                    : null,
              ),
            );
          },
        ),
      );
      final api = DeviceTokenApi(dio: dio);

      final id = await api.register('token-x', 'ANDROID');
      await api.deactivate(id);

      expect(id, 'device-1');
      expect(calls.first.path, 'notifications/devices/');
      expect(calls.first.data, {'token': 'token-x', 'platform': 'ANDROID'});
      expect((calls.first.data as Map).containsKey('user'), isFalse);
      expect(calls.last.path, 'notifications/devices/device-1/');
      expect(calls.last.method, 'DELETE');
    },
  );
}
