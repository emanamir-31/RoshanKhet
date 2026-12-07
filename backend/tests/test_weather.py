import json
import socket
from io import BytesIO
from unittest.mock import Mock, patch
from urllib.error import HTTPError

import pytest
from django.core.cache import cache
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.farms.models import Farm
from apps.weather.providers import OpenMeteoWeatherProvider, WeatherProviderError
from apps.weather.services import WeatherService, get_weather_provider


CURRENT = {
    "latitude": 33.68, "longitude": 73.05, "timezone": "Asia/Karachi",
    "current": {"time": "2026-08-21T12:00", "temperature_2m": 31.2,
        "apparent_temperature": 33.1, "relative_humidity_2m": 52, "precipitation": 0,
        "rain": 0, "weather_code": 1, "cloud_cover": 20, "wind_speed_10m": 8.5,
        "is_day": 1, "wind_direction_10m": 220, "wind_gusts_10m": 12.0}}
DAILY = {"latitude": 33.68, "longitude": 73.05, "timezone": "Asia/Karachi", "daily": {
    "time": ["2026-08-21"], "temperature_2m_min": [20.0], "temperature_2m_max": [41.0],
    "precipitation_probability_max": [80], "precipitation_sum": [30.0], "rain_sum": [28.0],
    "weather_code": [95], "wind_speed_10m_max": [45.0]}}


@pytest.fixture(autouse=True)
def disable_external_fallback(settings):
    settings.WEATHER_FALLBACK_PROVIDER = ""


@pytest.fixture
def user(db):
    return User.objects.create_user(email="weather@example.com", full_name="Weather User", latitude=33.6844, longitude=73.0479)


@pytest.fixture
def client(user):
    api = APIClient()
    api.force_authenticate(user)
    return api


def test_open_meteo_current_mapping():
    provider = OpenMeteoWeatherProvider()
    with patch.object(provider, "_request_json", return_value=CURRENT):
        result = provider.current(33.6844, 73.0479)
    assert result["temperature_c"] == 31.2
    assert result["wind_speed_kmh"] == 8.5
    assert result["condition"] == "Partly cloudy"
    assert result["source"] == "open_meteo"


def test_open_meteo_forecast_mapping():
    provider = OpenMeteoWeatherProvider()
    with patch.object(provider, "_request_json", return_value=DAILY):
        result = provider.forecast(33.6844, 73.0479, 7)
    assert result["days"][0]["precipitation_mm"] == 30.0
    assert result["days"][0]["condition"] == "Thunderstorm"
    assert result["forecast_days"] == 7


@pytest.mark.parametrize("query", ["latitude=91&longitude=1", "latitude=x&longitude=1", "latitude=1", "longitude=-181&latitude=1", "days=15"])
def test_coordinate_and_days_validation(client, query):
    assert client.get(f"/api/weather/forecast/?{query}").status_code == 400


def test_timeout_is_controlled():
    provider = OpenMeteoWeatherProvider(retries=0)
    with patch("apps.weather.providers.urlopen", side_effect=socket.timeout):
        with pytest.raises(WeatherProviderError):
            provider._request_json({"latitude": 1, "longitude": 1})


def test_http_5xx_is_controlled():
    provider = OpenMeteoWeatherProvider(retries=0)
    error = HTTPError("https://example.invalid", 503, "failure", {}, BytesIO())
    with patch("apps.weather.providers.urlopen", side_effect=error):
        with pytest.raises(WeatherProviderError):
            provider._request_json({"latitude": 1, "longitude": 1})


def test_malformed_json_is_controlled():
    provider = OpenMeteoWeatherProvider(retries=0)
    response = Mock()
    response.__enter__ = Mock(return_value=response)
    response.__exit__ = Mock(return_value=False)
    response.read.return_value = b"not-json"
    with patch("apps.weather.providers.urlopen", return_value=response):
        with pytest.raises(WeatherProviderError):
            provider._request_json({"latitude": 1, "longitude": 1})


def test_missing_fields_are_controlled():
    provider = OpenMeteoWeatherProvider()
    with patch.object(provider, "_request_json", return_value={"current": {"time": "now"}}):
        with pytest.raises(WeatherProviderError):
            provider.current(1, 1)


def test_non_object_response_is_controlled():
    provider = OpenMeteoWeatherProvider()
    with patch.object(provider, "_request_json", return_value=[]):
        with pytest.raises(WeatherProviderError):
            provider.current(1, 1)


def test_configured_mock_provider(settings):
    settings.WEATHER_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = True
    assert get_weather_provider().source == "mock"


def test_mock_provider_is_not_silent_when_disallowed(settings):
    settings.WEATHER_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = False
    with pytest.raises(Exception) as exc:
        get_weather_provider()
    assert exc.value.status_code == 503


def test_agricultural_advisories(settings):
    provider = Mock(source="open_meteo")
    provider.forecast.return_value = OpenMeteoWeatherProvider().forecast
    service = WeatherService(provider=provider)
    with patch.object(provider, "forecast", return_value={"provider": "open_meteo", "is_live": True,
            "latitude": 1, "longitude": 1, "attribution": "Weather data: Open-Meteo",
            "days": [{"date": "2026-08-21", "precipitation_mm": 30, "max_temperature_c": 41,
                      "min_temperature_c": 1, "max_wind_speed_kmh": 45}]}):
        result = service.get_alerts(1.2345, 2.3456, 1)
    assert len(result["alerts"]) == 4
    assert result["advisory_type"] == "agricultural_advisory"
    assert result["is_official_warning"] is False


def test_cache_avoids_duplicate_provider_calls(settings):
    cache.clear()
    provider = Mock(source="open_meteo")
    provider.current.return_value = {"temperature_c": 20}
    service = WeatherService(provider=provider)
    assert service.get_current_weather(5.12345, 6.12345) == {"temperature_c": 20}
    assert service.get_current_weather(5.12345, 6.12345) == {"temperature_c": 20}
    provider.current.assert_called_once()


def test_endpoint_authentication_is_preserved():
    assert APIClient().get("/api/weather/current/?latitude=1&longitude=1").status_code == 401


def test_coordinate_endpoint_and_owned_farm(client, user, settings):
    settings.WEATHER_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = True
    cache.clear()
    direct = client.get("/api/weather/current/?latitude=30&longitude=70")
    assert direct.status_code == 200
    assert direct.data["latitude"] == 30.0
    farm = Farm.objects.create(owner=user, name="Farm", area=1, district="Islamabad", province="ICT", latitude=31, longitude=71)
    via_farm = client.get(f"/api/weather/current/?farm={farm.public_id}")
    assert via_farm.status_code == 200
    assert via_farm.data["latitude"] == 31.0


def test_provider_error_uses_standard_envelope(client, settings):
    settings.WEATHER_PROVIDER = "open_meteo"
    cache.clear()
    with patch("apps.weather.providers.OpenMeteoWeatherProvider.current", side_effect=WeatherProviderError()):
        result = client.get("/api/weather/current/?latitude=1&longitude=1")
    assert result.status_code == 502
    assert result.data["error"]["code"] == "weather_provider_error"


@pytest.mark.parametrize("query", ["lat=91&lon=1", "lat=1&lon=-181", "lat=1", "lon=1", "lat=nan&lon=1", "lat=1&lon=inf", "lat=1&lon=2&latitude=3&longitude=4"])
def test_short_coordinate_validation(client, query):
    assert client.get(f"/api/weather/current/?{query}").status_code == 400


def test_short_coordinates_override_profile(client, settings):
    settings.WEATHER_PROVIDER = "open_meteo"
    cache.clear()
    with patch("apps.weather.providers.OpenMeteoWeatherProvider.current", return_value={"temperature_c": 12}) as provider:
        assert client.get("/api/weather/current/?lat=0&lon=0").status_code == 200
        provider.assert_called_once_with(0.0, 0.0)


def test_missing_coordinates_without_profile(client, user):
    user.latitude = user.longitude = None
    user.save()
    assert client.get("/api/weather/current/").status_code == 400


def test_profile_coordinates_remain_compatible(client, settings):
    settings.WEATHER_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = True
    cache.clear()
    result = client.get("/api/weather/current/")
    assert result.status_code == 200
    assert result.data["latitude"] == 33.6844


def test_distinct_locations_and_days_have_distinct_caches():
    cache.clear()
    provider = Mock(source="open_meteo")
    provider.current.side_effect = [{"temperature_c": 10}, {"temperature_c": 20}]
    provider.forecast.side_effect = [{"days": [1]}, {"days": [2]}, {"days": [3]}]
    service = WeatherService(provider)
    assert service.get_current_weather(30, 70)["temperature_c"] == 10
    assert service.get_current_weather(31, 71)["temperature_c"] == 20
    assert service.get_current_weather(30, 70)["temperature_c"] == 10
    assert provider.current.call_count == 2
    assert service.get_forecast(30, 70, 7) == {"days": [1]}
    assert service.get_forecast(30, 70, 3) == {"days": [2]}
    assert service.get_forecast(31, 71, 7) == {"days": [3]}
    assert service.get_forecast(30, 70, 7) == {"days": [1]}
    assert provider.forecast.call_count == 3


def test_provider_namespace_and_ttl(settings):
    settings.WEATHER_CURRENT_CACHE_SECONDS = 600
    settings.WEATHER_FORECAST_CACHE_SECONDS = 900
    provider = Mock(source="open_meteo")
    service = WeatherService(provider)
    with patch("apps.weather.services.cache.get", return_value=None), patch("apps.weather.services.cache.set") as put:
        service.get_current_weather(30.123456, 70.123456)
        assert put.call_args.args[0] == "weather:v2:open_meteo:current:30.1235:70.1235"
        assert put.call_args.args[2] == 600
        service.get_forecast(30, 70, 7)
        assert put.call_args.args[0].endswith(":30.0000:70.0000:7")
        assert put.call_args.args[2] == 900


def test_is_day_and_incoming_coordinates():
    provider = OpenMeteoWeatherProvider()
    with patch.object(provider, "_request_json", return_value=CURRENT) as request:
        result = provider.current(30, 70)
    assert result["is_day"] == 1
    assert request.call_args.args[0]["latitude"] == 30
    assert request.call_args.args[0]["longitude"] == 70
