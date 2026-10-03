from django.conf import settings
from django.core.cache import cache

from .providers import MockWeatherProvider, OpenMeteoWeatherProvider, WeatherConfigurationError


def get_weather_provider():
    name = settings.WEATHER_PROVIDER.lower().strip()
    if name == "open_meteo":
        return OpenMeteoWeatherProvider()
    if name == "mock" and settings.ALLOW_MOCK_PROVIDERS:
        return MockWeatherProvider()
    raise WeatherConfigurationError()


class WeatherService:
    def __init__(self, provider=None):
        self.provider = provider or get_weather_provider()

    @staticmethod
    def _key(kind, latitude, longitude, days=None):
        parts = ["weather", kind, f"{latitude:.4f}", f"{longitude:.4f}"]
        if days is not None:
            parts.append(str(days))
        return ":".join(parts)

    def get_current_weather(self, latitude, longitude):
        key = self._key(f"v2:{self.provider.source}:current", latitude, longitude)
        value = cache.get(key)
        if value is None:
            value = self.provider.current(latitude, longitude)
            cache.set(key, value, settings.WEATHER_CURRENT_CACHE_SECONDS)
        return value

    def get_forecast(self, latitude, longitude, days=None):
        days = days or settings.WEATHER_FORECAST_DAYS
        key = self._key(f"v2:{self.provider.source}:forecast", latitude, longitude, days)
        value = cache.get(key)
        if value is None:
            value = self.provider.forecast(latitude, longitude, days)
            cache.set(key, value, settings.WEATHER_FORECAST_CACHE_SECONDS)
        return value

    def get_alerts(self, latitude, longitude, days=None):
        forecast = self.get_forecast(latitude, longitude, days)
        advisories = []
        rules = (
            ("heavy_rain", "Heavy rain risk", "precipitation_mm", settings.WEATHER_HEAVY_RAIN_MM, lambda value, threshold: value >= threshold),
            ("high_temperature", "High temperature", "max_temperature_c", settings.WEATHER_HIGH_TEMP_C, lambda value, threshold: value >= threshold),
            ("low_temperature", "Frost or very low temperature", "min_temperature_c", settings.WEATHER_LOW_TEMP_C, lambda value, threshold: value <= threshold),
            ("strong_wind", "Strong wind", "max_wind_speed_kmh", settings.WEATHER_STRONG_WIND_KMH, lambda value, threshold: value >= threshold),
        )
        for day in forecast["days"]:
            for code, title, field, threshold, matches in rules:
                value = day.get(field)
                if value is not None and matches(value, threshold):
                    advisories.append({"type": code, "title": title, "date": day["date"], "value": value, "threshold": threshold})
        return {"provider": forecast["provider"], "source": "forecast_derived", "is_live": forecast["is_live"],
            "latitude": forecast["latitude"], "longitude": forecast["longitude"],
            "advisory_type": "agricultural_advisory", "is_official_warning": False, "alerts": advisories,
            "note": "Forecast-derived agricultural advisories; not official meteorological or government warnings.",
            "attribution": forecast["attribution"]}
