import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:roshan_khet/Core/Network/LocationService.dart';
import 'package:roshan_khet/Core/Network/WeatherService.dart';
import 'package:roshan_khet/Core/Network/WeatherController.dart';
import 'package:roshan_khet/Features/Home/WeatherCard.dart';

class FakePlatform extends GeolocatorPlatform {
  bool enabled = true, fail = false;
  LocationPermission permission = LocationPermission.whileInUse;
  int requests = 0, positions = 0;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positions++;
    if (fail) throw TimeoutException('No fix');
    return Position(
      latitude: 30,
      longitude: 70,
      timestamp: DateTime(2026),
      accuracy: 100,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

class FakeLocation extends LocationService {
  FakeLocation() : super(platform: FakePlatform());
  LocationResult result = const LocationResult(
    location: WeatherLocation(30, 70, 'gps', 'Current location'),
  );
  int calls = 0;
  @override
  Future<LocationResult> current({bool requestPermission = true}) async {
    calls++;
    return result;
  }
}

class FakeWeather extends WeatherService {
  FakeWeather() : super(dio: Dio());
  int calls = 0;
  bool fail = false;
  Completer<void>? gate;
  @override
  Future<Map<String, dynamic>> getCurrentWeather(
    WeatherLocation location,
  ) async {
    calls++;
    if (gate != null) await gate!.future;
    if (fail) throw Exception('offline');
    return {
      'temperature_c': 25,
      'condition': 'Clear sky',
      'relative_humidity_percent': 50,
      'wind_speed_kmh': 8,
    };
  }

  @override
  Future<Map<String, dynamic>> getForecast(
    WeatherLocation location, {
    int days = 7,
  }) async => {'days': []};
  @override
  Future<Map<String, dynamic>> getAlerts(
    WeatherLocation location, {
    int days = 7,
  }) async => {'alerts': []};
}

void main() {
  test('weather requests use lat/lon and seven-day forecast', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/'));
    final paths = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      paths.add(options.path);
      expect(options.queryParameters['lat'], 30);
      expect(options.queryParameters['lon'], 70);
      if (options.path != 'weather/current/') {
        expect(options.queryParameters['days'], 7);
      }
      handler.resolve(Response(requestOptions: options, data: <String, dynamic>{}, statusCode: 200));
    }));
    final service = WeatherService(dio: dio);
    const location = WeatherLocation(30, 70, 'gps', 'Current location');
    await service.getCurrentWeather(location);
    await service.getForecast(location);
    await service.getAlerts(location);
    expect(paths, ['weather/current/', 'weather/forecast/', 'weather/alerts/']);
  });
  test(
    'permission denied, permanent denial, disabled, timeout and GPS success',
    () async {
      final p = FakePlatform();
      final service = LocationService(platform: p);
      p.permission = LocationPermission.denied;
      expect((await service.current()).issue, LocationIssue.denied);
      expect(p.requests, 1);
      expect(p.positions, 0);
      p.permission = LocationPermission.deniedForever;
      expect((await service.current()).issue, LocationIssue.deniedForever);
      expect(p.requests, 1);
      p.enabled = false;
      expect((await service.current()).issue, LocationIssue.disabled);
      p.enabled = true;
      p.permission = LocationPermission.whileInUse;
      p.fail = true;
      expect((await service.current()).issue, LocationIssue.unavailable);
      p.fail = false;
      expect((await service.current()).location!.latitude, 30);
    },
  );
  test(
    'GPS wins, farm fallback, profile fallback and no fabricated location',
    () async {
      final gps = FakeLocation();
      final weather = FakeWeather();
      var farms = <dynamic>[
        {
          'public_id': 'a',
          'name': 'Chakwal Farm',
          'latitude': '31',
          'longitude': '71',
        },
      ];
      var profile = <String, dynamic>{'latitude': 32, 'longitude': 72};
      final c = WeatherController(
        locationService: gps,
        weatherService: weather,
        loadFarms: () async => farms,
        loadProfile: () async => profile,
      );
      await c.refresh();
      expect(c.location!.source, 'gps');
      gps.result = const LocationResult(issue: LocationIssue.denied);
      await c.refresh();
      expect(c.location!.label, 'Farm: Chakwal Farm');
      farms = [];
      await c.refresh();
      expect(c.location!.source, 'profile');
      profile = {};
      await c.refresh();
      expect(c.location, isNull);
      expect(c.current, isNull);
      expect(c.error, contains('Location required'));
      c.dispose();
    },
  );
  test(
    'multiple farms require selection; selected farm wins over profile',
    () async {
      final gps = FakeLocation()
        ..result = const LocationResult(issue: LocationIssue.unavailable);
      final c = WeatherController(
        locationService: gps,
        weatherService: FakeWeather(),
        loadFarms: () async => [
          {'public_id': 'a', 'name': 'A', 'latitude': 30, 'longitude': 70},
          {'public_id': 'b', 'name': 'B', 'latitude': 31, 'longitude': 71},
        ],
        loadProfile: () async => {'latitude': 32, 'longitude': 72},
      );
      await c.refresh();
      expect(c.location!.source, 'profile');
      c.selectedFarmId = 'b';
      await c.refresh();
      expect(c.location!.label, 'Farm: B');
      c.dispose();
    },
  );
  test(
    'manual refresh reacquires GPS; duplicates, jitter, movement and staleness',
    () async {
      final gps = FakeLocation();
      final weather = FakeWeather();
      var now = DateTime(2026);
      final c = WeatherController(
        locationService: gps,
        weatherService: weather,
        loadFarms: () async => [],
        loadProfile: () async => {},
        now: () => now,
      );
      weather.gate = Completer<void>();
      final first = c.refresh();
      final second = c.refresh();
      expect(identical(first, second), isTrue);
      expect(c.loading, isTrue);
      weather.gate!.complete();
      await first;
      expect(weather.calls, 1);
      expect(c.current, isNotNull);
      gps.result = const LocationResult(
        location: WeatherLocation(30.0001, 70, 'gps', 'Current location'),
      );
      await c.refresh(force: false);
      expect(weather.calls, 1);
      gps.result = const LocationResult(
        location: WeatherLocation(30.02, 70, 'gps', 'Current location'),
      );
      await c.refresh(force: false);
      expect(weather.calls, 2);
      await c.refresh();
      expect(weather.calls, 3);
      expect(gps.calls, 4);
      now = now.add(const Duration(minutes: 11));
      await c.refresh(force: false);
      expect(weather.calls, 4);
      weather.fail = true;
      await c.refresh();
      expect(c.error, contains('Weather unavailable'));
      expect(c.current, isNull);
      weather.fail = false;
      await c.refresh();
      expect(c.error, isNull);
      c.dispose();
    },
  );
  testWidgets('card loading, success, API error and retry', (tester) async {
    final weather = FakeWeather()..gate = Completer<void>();
    final c = WeatherController(
      locationService: FakeLocation(),
      weatherService: weather,
      loadFarms: () async => [],
      loadProfile: () async => {},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WeatherCard(controller: c)),
      ),
    );
    final pending = c.refresh();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    weather.gate!.complete();
    await pending;
    await tester.pump();
    expect(find.textContaining('Clear sky'), findsOneWidget);
    weather.fail = true;
    await c.refresh();
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    weather.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Clear sky'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
