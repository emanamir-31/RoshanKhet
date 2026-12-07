from datetime import datetime, timedelta, timezone
from io import BytesIO
from unittest.mock import Mock, patch
from urllib.error import HTTPError

import pytest
import requests
from django.core.cache import cache

from apps.weather.met_norway import MetNorwayWeatherProvider
from apps.weather.providers import WeatherProviderError
from apps.weather.services import WeatherWithFallback
from apps.admin_api.integrations import gemini_error_reason


def series():
    start = datetime(2026, 12, 8, 18, tzinfo=timezone.utc)  # 23:00 Pakistan
    return [{"time": (start+timedelta(hours=i)).isoformat(), "data": {
        "instant": {"details": {"air_temperature": 10+i, "wind_speed": 5, "relative_humidity": 60}},
        "next_1_hours": {"details": {"precipitation_amount": 2}, "summary": {"symbol_code": "rain"}},
        # This overlapping interval must not be counted as additional rain.
        "next_6_hours": {"details": {"precipitation_amount": 12}},
    }} for i in range(3)]


def test_current_converts_wind_and_keeps_unavailable_metrics_null():
    provider = MetNorwayWeatherProvider()
    with patch.object(provider, "_series", return_value=series()):
        value = provider.current(31, 74)
    assert value["wind_speed_kmh"] == 18
    assert value["provider"] == "met_norway" and value["data_kind"] == "forecast_estimate"
    assert value["apparent_temperature_c"] is None and value["rain_mm"] is None
    assert "CC BY 4.0" in value["attribution"]


def test_forecast_local_dates_do_not_double_count_overlapping_precipitation(settings):
    settings.TIME_ZONE = "Asia/Karachi"
    provider = MetNorwayWeatherProvider()
    with patch.object(provider, "_series", return_value=series()):
        value = provider.forecast(31, 74, 7)
    assert [row["date"] for row in value["days"]] == ["2026-12-08", "2026-12-09"]
    assert [row["precipitation_mm"] for row in value["days"]] == [2, 4]
    assert value["forecast_days"] == 2 and value["requested_days"] == 7
    assert all(row["is_partial_day"] for row in value["days"])


def test_six_hour_precipitation_is_prorated_at_local_midnight(settings):
    settings.TIME_ZONE = "Asia/Karachi"
    points = series()
    for point in points:
        del point["data"]["next_1_hours"]
    # Keep non-overlapping six-hour forecast timestamps.
    points = [points[0]]
    provider = MetNorwayWeatherProvider()
    with patch.object(provider, "_series", return_value=points):
        value = provider.forecast(31, 74, 7)
    assert value["days"][0]["precipitation_mm"] == 2
    # No invented temperatures for a day without any forecast samples.
    assert value["days"][0]["is_partial_day"]


def test_rate_limit_uses_independent_provider_and_cools_down_primary():
    cache.clear()
    provider = WeatherWithFallback()
    error = HTTPError("https://api.open-meteo.com", 429, "rate limited", {}, BytesIO())
    try:
        raise WeatherProviderError() from error
    except WeatherProviderError as failure:
        provider.primary = Mock()
        provider.primary.current.side_effect = failure
    provider.fallback = Mock()
    provider.fallback.current.return_value = {"provider": "met_norway"}
    assert provider.current(31, 74)["provider"] == "met_norway"
    assert provider.current(32, 75)["provider"] == "met_norway"
    provider.primary.current.assert_called_once()
    cache.clear()


def test_both_provider_failures_remain_errors():
    cache.clear()
    provider = WeatherWithFallback()
    provider.primary = Mock()
    provider.fallback = Mock()
    provider.primary.current.side_effect = WeatherProviderError()
    provider.fallback.current.side_effect = WeatherProviderError()
    with pytest.raises(WeatherProviderError):
        provider.current(31, 74)
    cache.clear()


def test_upstream_payload_cached_and_requests_identify_the_app():
    cache.clear()
    response = Mock()
    response.status_code = 200
    response.json.return_value = {"properties": {"timeseries": series()}}
    response.__enter__ = Mock(return_value=response)
    response.__exit__ = Mock(return_value=False)
    provider = MetNorwayWeatherProvider()
    with patch("apps.weather.met_norway.requests.get", return_value=response) as get:
        provider.current(31, 74)
        provider.forecast(31, 74, 7)
    get.assert_called_once()
    assert "RoshanKhet" in get.call_args.kwargs["headers"]["User-Agent"]
    assert get.call_args.kwargs.get("verify", True) is True
    cache.clear()


def test_fallback_timeout_does_not_return_fake_weather():
    cache.clear()
    with patch("apps.weather.met_norway.requests.get", side_effect=requests.Timeout):
        with pytest.raises(WeatherProviderError):
            MetNorwayWeatherProvider().current(31, 74)


@pytest.mark.parametrize("message,reason", [
    ("User location is not supported for API use", "unsupported_location"),
    ("Free tier not available; enable billing", "free_tier_unavailable"),
    ("Enable billing", "billing_prerequisite"),
    ("secret-text", "unspecified_prerequisite"),
])
def test_gemini_diagnostics_only_return_fixed_labels(message, reason):
    assert gemini_error_reason(message) == reason
