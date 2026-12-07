"""MET Norway forecast fallback, normalized to the existing weather contract.

Source: https://api.met.no/doc/locationforecast/HowTO (CC BY 4.0).
"""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo
import requests

from django.conf import settings
from django.core.cache import cache

from .providers import WeatherProvider, WeatherProviderError


class MetNorwayWeatherProvider(WeatherProvider):
    source = "met_norway"
    attribution = ("Data from MET Norway (https://api.met.no/), CC BY 4.0 "
                   "(https://creativecommons.org/licenses/by/4.0/). Normalized and aggregated by Roshan Khet.")

    def _series(self, latitude, longitude):
        key = f"weather:met:no:{latitude:.4f}:{longitude:.4f}"
        saved = cache.get(key)
        if saved is not None:
            return saved
        try:
            with requests.get("https://api.met.no/weatherapi/locationforecast/2.0/compact",
                params={"lat": f"{latitude:.4f}", "lon": f"{longitude:.4f}"},
                headers={"User-Agent": "RoshanKhet/1.0 (https://github.com/emanamir-31/RoshanKhet)", "Accept": "application/json"},
                timeout=(3, settings.WEATHER_HTTP_TIMEOUT_SECONDS), allow_redirects=False) as response:
                response.raise_for_status()
                if response.status_code != 200:
                    raise ValueError("Unexpected forecast response")
                series = response.json()["properties"]["timeseries"]
            if not series or not isinstance(series, list):
                raise ValueError("Empty forecast")
            for point in series:
                datetime.fromisoformat(point["time"].replace("Z", "+00:00"))
                details = point["data"]["instant"]["details"]
                if not all(isinstance(details.get(k), (int, float)) for k in ("air_temperature", "wind_speed")):
                    raise ValueError("Incomplete forecast")
        except (OSError, ValueError, KeyError, TypeError) as exc:
            raise WeatherProviderError() from exc
        # Reuse the same upstream response for current, forecast and alerts.
        cache.set(key, series, 1800)
        return series

    def _base(self, latitude, longitude):
        return {"provider": self.source, "source": self.source, "is_live": True,
            "latitude": latitude, "longitude": longitude, "timezone": settings.TIME_ZONE,
            "attribution": self.attribution, "data_kind": "forecast_estimate"}

    @staticmethod
    def _period(point):
        data = point["data"]
        for hours in (1, 6):
            period = data.get(f"next_{hours}_hours")
            if isinstance(period, dict):
                return hours, period
        return 0, {}

    @staticmethod
    def _condition(period):
        symbol = period.get("summary", {}).get("symbol_code", "")
        name = symbol.split("_")[0]
        return {"clearsky": "Clear sky", "fair": "Mostly clear", "partlycloudy": "Partly cloudy",
            "cloudy": "Cloudy", "fog": "Fog", "lightrain": "Light rain", "heavyrain": "Heavy rain",
            "rainshowers": "Rain showers", "lightrainshowers": "Light rain showers"}.get(
                name, name.replace("and", " and ").capitalize() or "Unknown")

    def current(self, latitude, longitude):
        point = self._series(latitude, longitude)[0]
        detail = point["data"]["instant"]["details"]
        hours, period = self._period(point)
        return {**self._base(latitude, longitude), "temperature_c": detail["air_temperature"],
            "apparent_temperature_c": None, "relative_humidity_percent": detail.get("relative_humidity"),
            "precipitation_mm": period.get("details", {}).get("precipitation_amount"),
            "precipitation_period_hours": hours or None, "rain_mm": None,
            "weather_code": None, "condition": self._condition(period),
            "cloud_cover_percent": detail.get("cloud_area_fraction"),
            "wind_speed_kmh": round(detail["wind_speed"] * 3.6, 2),
            "wind_direction_degrees": detail.get("wind_from_direction"),
            "wind_gusts_kmh": round(detail["wind_speed_of_gust"] * 3.6, 2) if detail.get("wind_speed_of_gust") is not None else None,
            "is_day": None, "observed_at": point["time"]}

    def forecast(self, latitude, longitude, days):
        series = self._series(latitude, longitude)
        zone = ZoneInfo(settings.TIME_ZONE)
        start = datetime.fromisoformat(series[0]["time"].replace("Z", "+00:00")).astimezone(zone).date()
        groups = defaultdict(lambda: {"temperatures": [], "winds": [], "precipitation": [], "coverage": 0.0, "conditions": []})
        for point in series:
            instant = datetime.fromisoformat(point["time"].replace("Z", "+00:00"))
            local_day = instant.astimezone(zone).date()
            detail = point["data"]["instant"]["details"]
            if start <= local_day < start+timedelta(days=days):
                row = groups[local_day]
                row["temperatures"].append(detail["air_temperature"])
                row["winds"].append(detail["wind_speed"] * 3.6)
                row["conditions"].append(self._condition(self._period(point)[1]))
            hours, period = self._period(point)
            # Choose non-overlapping 1h/6h periods and split only at local midnight.
            amount = period.get("details", {}).get("precipitation_amount")
            cursor, end = instant, instant+timedelta(hours=hours)
            while cursor < end:
                day = cursor.astimezone(zone).date()
                midnight = datetime.combine(day+timedelta(days=1), datetime.min.time(), tzinfo=zone).astimezone(timezone.utc)
                boundary = min(midnight, end)
                duration = (boundary-cursor).total_seconds()/3600
                if start <= day < start+timedelta(days=days):
                    row = groups[day]
                    row["coverage"] += duration
                    if amount is not None:
                        row["precipitation"].append(amount * duration/hours)
                cursor = boundary
        result = []
        for day, row in sorted(groups.items()):
            if not row["temperatures"]:
                continue
            result.append({"date": day.isoformat(), "min_temperature_c": min(row["temperatures"]),
                "max_temperature_c": max(row["temperatures"]), "max_wind_speed_kmh": round(max(row["winds"]), 2),
                "precipitation_probability_percent": None, "rain_mm": None,
                "precipitation_mm": round(sum(row["precipitation"]), 2) if row["precipitation"] else None,
                "weather_code": None, "condition": row["conditions"][0],
                "is_partial_day": row["coverage"] < 24})
        return {**self._base(latitude, longitude), "days": result, "forecast_days": len(result),
            "requested_days": days, "aggregation": "Forecast samples; precipitation intervals prorated at local midnight"}
