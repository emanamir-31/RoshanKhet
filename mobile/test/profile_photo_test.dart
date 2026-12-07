import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:roshan_khet/Core/Network/ProfileService.dart';
import 'package:roshan_khet/Core/Widgets/profile_avatar.dart';
import 'package:roshan_khet/Features/Profile/EditProfileScreen.dart';
import 'package:roshan_khet/Features/Profile/ProfileScreen.dart';

Uint8List photo() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);
Map<String, dynamic> profile() => {
  'full_name': 'Ayesha Khan',
  'phone': '03001234567',
  'city': 'Lahore',
  'district': 'Lahore',
  'province': 'Punjab',
  'role': 'FARMER',
  'profile_image': null,
};

void main() {
  test(
    'photo update sends one multipart PATCH with the selected bytes and filename',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid/api/'));
      final bytes = photo();
      final revision = ProfileService.changes.value;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) async {
            expect(request.method, 'PATCH');
            expect(request.path, 'accounts/me/');
            final body = request.data as FormData;
            expect(Map.fromEntries(body.fields)['full_name'], 'Ayesha Khan');
            expect(body.files.single.key, 'profile_image');
            expect(body.files.single.value.filename, 'selected.png');
            final received = await body.files.single.value
                .finalize()
                .fold<List<int>>([], (a, b) => a..addAll(b));
            expect(received, orderedEquals(bytes));
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  ...profile(),
                  'profile_image': 'https://test.invalid/stored.png',
                },
              ),
            );
          },
        ),
      );
      final result = await ProfileService(dio: dio).updateProfile(
        {'full_name': 'Ayesha Khan'},
        photoBytes: bytes,
        photoName: 'selected.png',
      );
      expect(result['profile_image'], endsWith('/stored.png'));
      expect(ProfileService.changes.value, revision + 1);
    },
  );

  test(
    'empty oversized and unsupported photos are rejected before any request',
    () async {
      final dio = Dio();
      var calls = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (_, _) {
            calls++;
          },
        ),
      );
      final service = ProfileService(dio: dio);
      for (final data in [Uint8List(0), Uint8List(5 * 1024 * 1024 + 1)]) {
        await expectLater(
          service.updateProfile({}, photoBytes: data, photoName: 'photo.jpg'),
          throwsA(isA<ProfilePhotoException>()),
        );
      }
      await expectLater(
        service.updateProfile({}, photoBytes: photo(), photoName: 'file.txt'),
        throwsA(isA<ProfilePhotoException>()),
      );
      expect(calls, 0);
    },
  );

  testWidgets(
    'gallery selection previews then saves the image with the existing profile',
    (tester) async {
      final dio = Dio();
      final calls = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            calls.add(request);
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: profile(),
              ),
            );
          },
        ),
      );
      final sources = <ImageSource>[];
      await tester.pumpWidget(
        MaterialApp(
          home: EditProfileScreen(
            profile: profile(),
            service: ProfileService(dio: dio),
            pickPhoto: (source) async {
              sources.add(source);
              return XFile.fromData(
                photo(),
                path: 'profile.png',
                name: 'profile.png',
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Add / change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(sources, [ImageSource.gallery]);
      expect(
        tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).bytes,
        orderedEquals(photo()),
      );
      await tester.scrollUntilVisible(
        find.text('Save Changes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(calls, hasLength(1));
      expect(
        (calls.single.data as FormData).files.single.value.filename,
        'profile.png',
      );
    },
  );

  testWidgets(
    'cancelled camera selection retains the existing photo and makes no upload',
    (tester) async {
      var uploads = 0;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (_, _) {
            uploads++;
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: EditProfileScreen(
            profile: profile(),
            service: ProfileService(dio: dio),
            pickPhoto: (source) async {
              expect(source, ImageSource.camera);
              return null;
            },
          ),
        ),
      );
      await tester.tap(find.text('Add / change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).bytes,
        isNull,
      );
      expect(uploads, 0);
    },
  );

  testWidgets('failed upload keeps the selection available for retry', (
    tester,
  ) async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.reject(
            DioException(
              requestOptions: request,
              response: Response(
                requestOptions: request,
                statusCode: 400,
                data: {
                  'error': {
                    'details': {
                      'profile_image': ['The image is invalid.'],
                    },
                  },
                },
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfileScreen(
          profile: profile(),
          service: ProfileService(dio: dio),
          pickPhoto: (_) async =>
              XFile.fromData(photo(), path: 'profile.png', name: 'profile.png'),
        ),
      ),
    );
    await tester.tap(find.text('Add / change photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save Changes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('The image is invalid.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(ProfileAvatar),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).bytes,
      isNotNull,
    );
    await tester.scrollUntilVisible(
      find.text('Save Changes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save Changes'), findsOneWidget);
  });

  testWidgets('profile page loads the persisted avatar URL after reopening', (
    tester,
  ) async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                ...profile(),
                'profile_image': 'https://test.invalid/saved-profile.png',
              },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(service: ProfileService(dio: dio)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).imageUrl,
      'https://test.invalid/saved-profile.png',
    );
    expect(find.text('Add / change photo'), findsOneWidget);
  });
}
