import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../Core/Network/WeatherController.dart';
import '../../Core/Network/LocationService.dart';
import '../../Core/Widgets/prototype_widgets.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.controller});
  final WeatherController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      final weather = c.current;
      final issue = switch (c.locationIssue) {
        LocationIssue.disabled => 'Device location services are disabled.',
        LocationIssue.denied =>
          'Location permission denied. Retry to allow access.',
        LocationIssue.deniedForever =>
          'Location permission permanently denied. Enable it in app settings.',
        LocationIssue.unavailable =>
          'Current device location could not be obtained.',
        null => null,
      };
      return TonalCard(
        color: const Color(0xFFFFD87C),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.location?.label ?? 'Weather',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh weather',
                  onPressed: c.loading ? null : () => c.refresh(),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (c.loading) const LinearProgressIndicator(),
            if (issue != null) Text(issue),
            if (c.locationIssue == LocationIssue.disabled ||
                c.locationIssue == LocationIssue.deniedForever)
              TextButton(
                onPressed: () async {
                  final opened = c.locationIssue == LocationIssue.disabled
                      ? await Geolocator.openLocationSettings()
                      : await Geolocator.openAppSettings();
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Open your device settings to enable location access.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Open settings'),
              ),
            if (c.locationIssue != null && c.farms.length > 1)
              DropdownButton<String>(
                isExpanded: true,
                hint: const Text('Select fallback farm'),
                value:
                    c.farms.any(
                      (f) => f['public_id'].toString() == c.selectedFarmId,
                    )
                    ? c.selectedFarmId
                    : null,
                items: c.farms
                    .map(
                      (f) => DropdownMenuItem(
                        value: f['public_id'].toString(),
                        child: Text('${f['name']}'),
                      ),
                    )
                    .toList(),
                onChanged: c.loading
                    ? null
                    : (id) {
                        c.selectedFarmId = id;
                        c.refresh(requestPermission: false);
                      },
              ),
            if (c.error != null) ...[
              Text(c.error!),
              TextButton(
                onPressed: c.loading ? null : () => c.refresh(),
                child: const Text('Retry'),
              ),
            ],
            if (weather != null && c.error == null) ...[
              Text(
                '${weather['temperature_c'] ?? '--'} \u00b0C | ${weather['condition'] ?? 'Condition unavailable'}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Humidity: ${weather['relative_humidity_percent'] ?? '--'}% | Wind: ${weather['wind_speed_kmh'] ?? '--'} km/h',
              ),
              if (weather['precipitation_mm'] != null)
                Text('Precipitation: ${weather['precipitation_mm']} mm'),
              if (weather['rain_mm'] != null)
                Text('Rain: ${weather['rain_mm']} mm'),
              const SizedBox(height: 8),
              const Text(
                'Agricultural advisories',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              if ((c.advisories?['alerts'] as List? ?? []).isEmpty)
                const Text('No forecast-based advisories for this location.'),
              ...(c.advisories?['alerts'] as List? ?? []).map(
                (a) => Text('${a['date']}: ${a['title']}'),
              ),
              const Text(
                'Forecast-derived advice; not official government warnings.',
                style: TextStyle(fontSize: 11),
              ),
              if (weather['observed_at'] != null)
                Text(
                  'Observed: ${weather['observed_at']} ${weather['timezone'] ?? ''}',
                  style: const TextStyle(fontSize: 11),
                ),
              if (c.updatedAt != null)
                Text(
                  'Last updated: ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(c.updatedAt!.toLocal()))}',
                  style: const TextStyle(fontSize: 11),
                ),
              Text(
                '${weather['attribution'] ?? 'Weather data: Open-Meteo'}',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      );
    },
  );
}
