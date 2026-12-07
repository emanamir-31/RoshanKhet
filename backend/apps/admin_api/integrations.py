"""Super-admin diagnostics; never return credentials or signed object URLs."""
from urllib.parse import urlsplit

from django.conf import settings
from django.core.cache import cache
from rest_framework.response import Response
from rest_framework.views import APIView
import requests

from common.permissions import IsSuperAdmin


def gemini_error_reason(message):
    """Return fixed diagnostic labels, never upstream text or credentials."""
    message = str(message).lower()
    for words, reason in [
        (("location", "not supported"), "unsupported_location"),
        (("free tier",), "free_tier_unavailable"),
        (("billing",), "billing_prerequisite"),
        (("disabled",), "project_or_api_disabled"),
    ]:
        if all(word in message for word in words):
            return reason
    return "unspecified_prerequisite"


class IntegrationStatus(APIView):
    permission_classes = [IsSuperAdmin]

    def get(self, request):
        return Response({
            "wheat_provider": settings.WHEAT_VALIDATION_PROVIDER,
            "gemini_model": settings.GEMINI_WHEAT_MODEL,
            "gemini_key_present": bool(settings.GEMINI_API_KEY.strip()),
            "weather_provider": settings.WEATHER_PROVIDER,
            "weather_fallback": settings.WEATHER_FALLBACK_PROVIDER,
            "weather_host": urlsplit(settings.OPEN_METEO_BASE_URL).hostname,
            "storage_backend": settings.STORAGES["default"]["BACKEND"],
            "storage_signature": settings.STORAGES["default"].get("OPTIONS", {}).get("signature_version"),
        })

    def post(self, request):
        # Read-only probes, bounded and cached. No image inference or payments.
        previous = cache.get("admin:integration-probes:v1")
        if previous is not None:
            return Response(previous)
        result = {}
        if settings.GEMINI_API_KEY.strip():
            try:
                r = requests.get("https://generativelanguage.googleapis.com/v1beta/models",
                    headers={"x-goog-api-key": settings.GEMINI_API_KEY},
                    timeout=(3, 8), allow_redirects=False)
                body = r.json()
                result["gemini"] = {"http_status": r.status_code,
                    "error_status": body.get("error", {}).get("status"),
                    "error_reason": gemini_error_reason(body.get("error", {}).get("message", "")) if r.status_code != 200 else None,
                    "configured_model_listed": any(m.get("name") == "models/"+settings.GEMINI_WHEAT_MODEL
                        for m in body.get("models", []))}
            except (requests.RequestException, ValueError, TypeError):
                result["gemini"] = {"unavailable": True}
        else:
            result["gemini"] = {"key_missing": True}
        from apps.weather.services import WeatherService
        try:
            weather = WeatherService().get_current_weather(31.5204, 74.3587)
            result["weather"] = {"live": weather["is_live"], "provider": weather["provider"]}
        except Exception as exc:
            cause = exc.__cause__
            result["weather"] = {"unavailable": True, "error_type": type(cause).__name__,
                "upstream_status": getattr(cause, "code", None)}
        from apps.market_prices.models import MarketPrice, MandiSyncState
        result["mandi"] = {"observations": MarketPrice.objects.filter(source="AMIS", is_active=True).count(),
            "last_error": MandiSyncState.objects.filter(provider="AMIS", commodity="Wheat")
                .values_list("last_error", flat=True).first() or ""}
        cache.set("admin:integration-probes:v1", result, 60)
        return Response(result)
