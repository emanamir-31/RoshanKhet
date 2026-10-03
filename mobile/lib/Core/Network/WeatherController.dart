import 'package:flutter/foundation.dart';
import 'FarmService.dart';
import 'ProfileService.dart';
import 'LocationService.dart';
import 'WeatherService.dart';

class WeatherController extends ChangeNotifier {
  WeatherController({
    LocationService? locationService,
    WeatherService? weatherService,
    Future<List<dynamic>> Function()? loadFarms,
    Future<Map<String, dynamic>> Function()? loadProfile,
    DateTime Function()? now,
  }) : _locationService = locationService ?? LocationService(),
       _weatherService = weatherService ?? WeatherService(),
       _loadFarms = loadFarms ?? FarmService().getFarms,
       _loadProfile = loadProfile ?? ProfileService().getMe,
       _now = now ?? DateTime.now;
  final LocationService _locationService;
  final WeatherService _weatherService;
  final Future<List<dynamic>> Function() _loadFarms;
  final Future<Map<String, dynamic>> Function() _loadProfile;
  final DateTime Function() _now;
  WeatherLocation? location;
  LocationIssue? locationIssue;
  List<Map<String, dynamic>> farms = [];
  String? selectedFarmId;
  Map<String, dynamic>? current, forecast, advisories;
  String? error;
  DateTime? updatedAt;
  bool loading = false, _disposed = false;
  Future<void>? _pending;
  bool get stale =>
      updatedAt == null ||
      _now().difference(updatedAt!) >= const Duration(minutes: 10);
  Future<void> refresh({bool force = true, bool requestPermission = true}) {
    return _pending ??= _refresh(
      force,
      requestPermission,
    ).whenComplete(() => _pending = null);
  }

  Future<void> _refresh(bool force, bool requestPermission) async {
    loading = true;
    _notify();
    try {
      final result = await _locationService.current(
        requestPermission: requestPermission,
      );
      locationIssue = result.issue;
      var next = result.location;
      if (next == null) {
        try {
          farms = (await _loadFarms())
              .map((f) => Map<String, dynamic>.from(f as Map))
              .toList();
          final selected = farms
              .where((f) => f['public_id'].toString() == selectedFarmId)
              .firstOrNull;
          final defaults = farms.where((f) => f['is_default'] == true);
          final farm =
              selected ??
              defaults.firstOrNull ??
              (farms.length == 1 ? farms.first : null);
          if (farm != null) {
            next = WeatherLocation.fromMap(
              farm,
              'farm',
              'Farm: ${farm['name']}',
            );
          }
        } catch (_) {
          /* Profile fallback remains available if farms cannot load. */
        }
        if (next == null) {
          try {
            next = WeatherLocation.fromMap(
              await _loadProfile(),
              'profile',
              'Saved profile location',
            );
          } catch (_) {
            /* No fabricated location on API failure. */
          }
        }
      }
      if (next == null) {
        current = forecast = advisories = null;
        location = null;
        updatedAt = null;
        error =
            'Location required. Enable device location, select a farm with coordinates, or save profile coordinates.';
        return;
      }
      final changed =
          location == null ||
          location!.source != next.source ||
          location!.label != next.label ||
          location!.distanceTo(next) >= 750;
      if (!force && !stale && !changed && error == null) return;
      location = next;
      current = forecast = advisories = null;
      updatedAt = null;
      error = null;
      _notify();
      final values = await Future.wait([
        _weatherService.getCurrentWeather(next),
        _weatherService.getForecast(next),
        _weatherService.getAlerts(next),
      ]);
      current = values[0];
      forecast = values[1];
      advisories = values[2];
      updatedAt = _now();
    } catch (_) {
      error = 'Weather unavailable. Check your connection and retry.';
    } finally {
      loading = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
