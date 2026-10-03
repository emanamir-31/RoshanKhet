import json
import socket
from abc import ABC, abstractmethod
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import urlopen

from django.conf import settings
from rest_framework import status
from rest_framework.exceptions import APIException


class WeatherProviderError(APIException):
    status_code = status.HTTP_502_BAD_GATEWAY
    default_detail = "The weather service is temporarily unavailable."
    default_code = "weather_provider_error"


class WeatherConfigurationError(APIException):
    status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    default_detail = "The weather service is not configured."
    default_code = "weather_configuration_error"


class WeatherProvider(ABC):
    @abstractmethod
    def current(self, latitude, longitude): ...

    @abstractmethod
    def forecast(self, latitude, longitude, days): ...


class MockWeatherProvider(WeatherProvider):
    """Explicit development/test provider; values are illustrative, not live."""
    source = "mock"

    def current(self, latitude, longitude):
        return {"provider": self.source, "source": self.source, "is_live": False,
                "latitude": latitude, "longitude": longitude, "temperature_c": 25.0,
                "apparent_temperature_c": 25.0, "relative_humidity_percent": 50,
                "precipitation_mm": 0.0, "rain_mm": 0.0, "weather_code": 0,
                "condition": "Mock clear", "cloud_cover_percent": 0,
                "wind_speed_kmh": 0.0, "wind_direction_degrees": 0,
                "wind_gusts_kmh": 0.0, "observed_at": None,
                "attribution": "Mock weather data (development only)"}

    def forecast(self, latitude, longitude, days):
        return {"provider": self.source, "source": self.source, "is_live": False,
                "latitude": latitude, "longitude": longitude, "timezone": settings.TIME_ZONE,
                "days": [], "forecast_days": days,
                "attribution": "Mock weather data (development only)"}


class OpenMeteoWeatherProvider(WeatherProvider):
    source = "open_meteo"
    attribution = "Weather data: Open-Meteo"

    @staticmethod
    def condition(code):
        if code == 0: return "Clear sky"
        if code in (1, 2, 3): return "Partly cloudy"
        if code in (45, 48): return "Fog"
        if code in (51, 53, 55, 56, 57): return "Drizzle"
        if code in (61, 63, 65, 66, 67): return "Rain"
        if code in (71, 73, 75, 77): return "Snow"
        if code in (80, 81, 82, 85, 86): return "Showers"
        if code in (95, 96, 99): return "Thunderstorm"
        return "Unknown"

    def __init__(self, base_url=None, timeout=None, retries=None):
        self.base_url = (base_url or settings.OPEN_METEO_BASE_URL).rstrip("/")
        self.timeout = timeout if timeout is not None else settings.WEATHER_HTTP_TIMEOUT_SECONDS
        self.retries = retries if retries is not None else settings.WEATHER_HTTP_RETRIES

    def _request_json(self, params):
        url = f"{self.base_url}/forecast?{urlencode(params, doseq=True)}"
        for attempt in range(self.retries + 1):
            try:
                with urlopen(url, timeout=self.timeout) as result:  # noqa: S310 - configured server-side URL
                    return json.loads(result.read().decode("utf-8"))
            except HTTPError as exc:
                if exc.code < 500 or attempt == self.retries:
                    raise WeatherProviderError() from exc
            except (URLError, TimeoutError, socket.timeout, json.JSONDecodeError, UnicodeDecodeError) as exc:
                malformed = isinstance(exc, (json.JSONDecodeError, UnicodeDecodeError))
                if attempt == self.retries or malformed:
                    raise WeatherProviderError() from exc
        raise WeatherProviderError()

    @staticmethod
    def _required(data, section, fields):
        if not isinstance(data, dict):
            raise WeatherProviderError("The weather provider returned a malformed response.")
        values = data.get(section)
        if not isinstance(values, dict) or any(field not in values for field in fields):
            raise WeatherProviderError("The weather provider returned an incomplete response.")
        return values

    def current(self, latitude, longitude):
        fields = ["temperature_2m", "apparent_temperature", "relative_humidity_2m", "precipitation", "rain", "weather_code", "cloud_cover", "wind_speed_10m", "wind_direction_10m", "wind_gusts_10m", "is_day"]
        data = self._request_json({"latitude": latitude, "longitude": longitude, "current": ",".join(fields),
            "temperature_unit": "celsius", "wind_speed_unit": "kmh", "precipitation_unit": "mm", "timezone": "auto"})
        current = self._required(data, "current", ["time", *fields])
        return {"provider": self.source, "source": self.source, "is_live": True,
            "latitude": data.get("latitude", latitude), "longitude": data.get("longitude", longitude),
            "temperature_c": current["temperature_2m"], "apparent_temperature_c": current["apparent_temperature"],
            "relative_humidity_percent": current["relative_humidity_2m"], "precipitation_mm": current["precipitation"],
            "rain_mm": current["rain"], "weather_code": current["weather_code"],
            "condition": self.condition(current["weather_code"]),
            "cloud_cover_percent": current["cloud_cover"], "wind_speed_kmh": current["wind_speed_10m"],
            "wind_direction_degrees": current["wind_direction_10m"], "wind_gusts_kmh": current["wind_gusts_10m"],
            "is_day": current["is_day"], "observed_at": current["time"], "timezone": data.get("timezone"), "attribution": self.attribution}

    def forecast(self, latitude, longitude, days):
        fields = ["temperature_2m_min", "temperature_2m_max", "precipitation_probability_max", "precipitation_sum", "rain_sum", "weather_code", "wind_speed_10m_max"]
        data = self._request_json({"latitude": latitude, "longitude": longitude, "daily": ",".join(fields),
            "forecast_days": days, "temperature_unit": "celsius", "wind_speed_unit": "kmh",
            "precipitation_unit": "mm", "timezone": "auto"})
        daily = self._required(data, "daily", ["time", *fields])
        if not isinstance(daily["time"], list) or any(not isinstance(daily[field], list) or len(daily[field]) != len(daily["time"]) for field in fields):
            raise WeatherProviderError("The weather provider returned an incomplete response.")
        rows = [{"date": daily["time"][i], "min_temperature_c": daily["temperature_2m_min"][i],
            "max_temperature_c": daily["temperature_2m_max"][i],
            "precipitation_probability_percent": daily["precipitation_probability_max"][i],
            "precipitation_mm": daily["precipitation_sum"][i], "rain_mm": daily["rain_sum"][i],
            "weather_code": daily["weather_code"][i], "condition": self.condition(daily["weather_code"][i]),
            "max_wind_speed_kmh": daily["wind_speed_10m_max"][i]}
            for i in range(len(daily["time"]))]
        return {"provider": self.source, "source": self.source, "is_live": True,
            "latitude": data.get("latitude", latitude), "longitude": data.get("longitude", longitude),
            "timezone": data.get("timezone"), "forecast_days": days, "days": rows, "attribution": self.attribution}
