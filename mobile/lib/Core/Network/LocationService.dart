import 'package:geolocator/geolocator.dart';

enum LocationIssue { disabled, denied, deniedForever, unavailable }

class WeatherLocation {
  const WeatherLocation(this.latitude, this.longitude, this.source, this.label);
  final double latitude, longitude;
  final String source, label;
  static WeatherLocation? fromMap(
    Map<String, dynamic> data,
    String source,
    String label,
  ) {
    final lat = double.tryParse('${data['latitude']}');
    final lon = double.tryParse('${data['longitude']}');
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180) {
      return null;
    }
    return WeatherLocation(lat, lon, source, label);
  }

  double distanceTo(WeatherLocation other) => Geolocator.distanceBetween(
    latitude,
    longitude,
    other.latitude,
    other.longitude,
  );
}

class LocationResult {
  const LocationResult({this.location, this.issue});
  final WeatherLocation? location;
  final LocationIssue? issue;
}

class LocationService {
  LocationService({GeolocatorPlatform? platform})
    : _platform = platform ?? GeolocatorPlatform.instance;
  final GeolocatorPlatform _platform;
  Future<LocationResult> current({bool requestPermission = true}) async {
    try {
      if (!await _platform.isLocationServiceEnabled()) {
        return const LocationResult(issue: LocationIssue.disabled);
      }
      var permission = await _platform.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await _platform.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(issue: LocationIssue.deniedForever);
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return const LocationResult(issue: LocationIssue.denied);
      }
      final position = await _platform
          .getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 12),
            ),
          )
          .timeout(const Duration(seconds: 15));
      final location = WeatherLocation.fromMap(
        {'latitude': position.latitude, 'longitude': position.longitude},
        'gps',
        'Current location',
      );
      return LocationResult(
        location: location,
        issue: location == null ? LocationIssue.unavailable : null,
      );
    } catch (_) {
      return const LocationResult(issue: LocationIssue.unavailable);
    }
  }
}
