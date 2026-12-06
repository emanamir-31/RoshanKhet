import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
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
      final isUrdu = context.isUrdu;
      final c = controller;
      final weather = c.current;
      final issue = switch (c.locationIssue) {
        LocationIssue.disabled => context.l10n(
          'Device location services are disabled.',
          'ڈیوائس کی لوکیشن سروس بند ہے۔',
        ),
        LocationIssue.denied => context.l10n(
          'Location permission denied. Retry to allow access.',
          'لوکیشن کی اجازت نہیں ملی۔ اجازت دینے کے لیے دوبارہ کوشش کریں۔',
        ),
        LocationIssue.deniedForever => context.l10n(
          'Location permission permanently denied. Enable it in app settings.',
          'لوکیشن کی اجازت مستقل طور پر بند ہے۔ ایپ کی ترتیبات میں جا کر اسے فعال کریں۔',
        ),
        LocationIssue.unavailable => context.l10n(
          'Current device location could not be obtained.',
          'ڈیوائس کا موجودہ مقام حاصل نہیں ہو سکا۔',
        ),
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
                    AppStrings.weatherLocationLabel(c.location?.label, isUrdu: isUrdu),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n('Refresh weather', 'موسم تازہ کریں'),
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
                      SnackBar(
                        content: Text(
                          context.l10n(
                            'Open your device settings to enable location access.',
                            'لوکیشن تک رسائی فعال کرنے کے لیے اپنے فون کی ترتیبات کھولیں۔',
                          ),
                        ),
                      ),
                    );
                  }
                },
                child: Text(context.l10n('Open settings', 'ترتیبات کھولیں')),
              ),
            if (c.locationIssue != null && c.farms.length > 1)
              DropdownButton<String>(
                isExpanded: true,
                hint: Text(context.l10n('Select fallback farm', 'متبادل فارم منتخب کریں')),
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
              Text(AppStrings.weatherError(c.error, isUrdu: isUrdu)),
              TextButton(
                onPressed: c.loading ? null : () => c.refresh(),
                child: Text(context.l10n('Retry', 'دوبارہ کوشش کریں')),
              ),
            ],
            if (weather != null && c.error == null) ...[
              Text(
                '${weather['temperature_c'] ?? '--'} \u00b0C | ${AppStrings.weatherCondition(weather['condition']?.toString(), isUrdu: isUrdu)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                context.l10n(
                  'Humidity: ${weather['relative_humidity_percent'] ?? '--'}% | Wind: ${weather['wind_speed_kmh'] ?? '--'} km/h',
                  'نمی: ${weather['relative_humidity_percent'] ?? '--'}% | ہوا: ${weather['wind_speed_kmh'] ?? '--'} کلومیٹر/گھنٹہ',
                ),
              ),
              if (weather['precipitation_mm'] != null)
                Text(
                  context.l10n(
                    'Precipitation: ${weather['precipitation_mm']} mm',
                    'بارش کا امکان/مقدار: ${weather['precipitation_mm']} ملی میٹر',
                  ),
                ),
              if (weather['rain_mm'] != null)
                Text(
                  context.l10n(
                    'Rain: ${weather['rain_mm']} mm',
                    'بارش: ${weather['rain_mm']} ملی میٹر',
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                context.l10n('Agricultural advisories', 'زرعی ہدایات'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if ((c.advisories?['alerts'] as List? ?? []).isEmpty)
                Text(
                  context.l10n(
                    'No forecast-based advisories for this location.',
                    'اس مقام کے لیے پیش گوئی پر مبنی کوئی ہدایت نہیں ہے۔',
                  ),
                ),
              ...(c.advisories?['alerts'] as List? ?? []).map(
                (a) => Text('${a['date']}: ${a['title']}'),
              ),
              Text(
                context.l10n(
                  'Forecast-derived advice; not official government warnings.',
                  'پیش گوئی پر مبنی مشورہ؛ یہ سرکاری انتباہ نہیں ہے۔',
                ),
                style: const TextStyle(fontSize: 11),
              ),
              if (weather['observed_at'] != null)
                Text(
                  context.l10n(
                    'Observed: ${weather['observed_at']} ${weather['timezone'] ?? ''}',
                    'مشاہدہ: ${weather['observed_at']} ${weather['timezone'] ?? ''}',
                  ),
                  style: const TextStyle(fontSize: 11),
                ),
              if (c.updatedAt != null)
                Text(
                  context.l10n(
                    'Last updated: ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(c.updatedAt!.toLocal()))}',
                    'آخری اپڈیٹ: ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(c.updatedAt!.toLocal()))}',
                  ),
                  style: const TextStyle(fontSize: 11),
                ),
              Text(
                context.l10n(
                  '${weather['attribution'] ?? 'Weather data: Open-Meteo'}',
                  'موسمی ڈیٹا: Open-Meteo',
                ),
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      );
    },
  );
}
