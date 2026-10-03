from rest_framework import response, serializers, views
from apps.farms.models import Farm
from .serializers import WeatherQuerySerializer
from .services import WeatherService
from drf_spectacular.utils import OpenApiParameter, OpenApiResponse, extend_schema
from drf_spectacular.types import OpenApiTypes

PARAMETERS = [
    OpenApiParameter("lat", float, description="Device latitude, -90 to 90; provide with lon."),
    OpenApiParameter("lon", float, description="Device longitude, -180 to 180; provide with lat."),
    OpenApiParameter("latitude", float, description="Latitude from -90 to 90; provide with longitude."),
    OpenApiParameter("longitude", float, description="Longitude from -180 to 180; provide with latitude."),
    OpenApiParameter("farm", OpenApiTypes.UUID, description="UUID of an owned farm (admins may access any farm)."),
]
DAYS_PARAMETER = OpenApiParameter("days", int, description="Forecast length, 1 to 14 days (server default: 7).")
ERRORS = {400: OpenApiResponse(description="Invalid coordinates or days."),
          502: OpenApiResponse(description="Upstream weather provider failed."),
          503: OpenApiResponse(description="Weather provider is not configured.")}


class CoordinateMixin:
    def query(self, request, allow_days=False):
        serializer = WeatherQuerySerializer(data=request.query_params)
        serializer.is_valid(raise_exception=True)
        values = serializer.validated_data
        farm_id = values.get("farm")
        if farm_id:
            qs = Farm.objects.all() if request.user.role == "ADMIN" else Farm.objects.filter(owner=request.user)
            try:
                farm = qs.get(public_id=farm_id)
            except Farm.DoesNotExist:
                raise serializers.ValidationError({"farm": "Farm not found or not accessible."})
            latitude, longitude = farm.latitude, farm.longitude
        elif "latitude" in values:
            latitude, longitude = values["latitude"], values["longitude"]
        else:
            latitude, longitude = request.user.latitude, request.user.longitude
        if latitude is None or longitude is None:
            raise serializers.ValidationError({"coordinates": "Latitude and longitude are required on the user, query, or selected farm."})
        coordinates = WeatherQuerySerializer(data={"latitude": latitude, "longitude": longitude})
        coordinates.is_valid(raise_exception=True)
        return float(latitude), float(longitude), values.get("days") if allow_days else None


class Current(CoordinateMixin, views.APIView):
    @extend_schema(parameters=PARAMETERS, responses={200: OpenApiTypes.OBJECT, **ERRORS}, description="Current metric weather (°C, mm, km/h).")
    def get(self, request):
        latitude, longitude, _ = self.query(request)
        return response.Response(WeatherService().get_current_weather(latitude, longitude))


class Forecast(CoordinateMixin, views.APIView):
    @extend_schema(parameters=[*PARAMETERS, DAYS_PARAMETER], responses={200: OpenApiTypes.OBJECT, **ERRORS}, description="Daily metric weather forecast (°C, mm, km/h).")
    def get(self, request):
        latitude, longitude, days = self.query(request, allow_days=True)
        return response.Response(WeatherService().get_forecast(latitude, longitude, days))


class Alerts(CoordinateMixin, views.APIView):
    @extend_schema(parameters=[*PARAMETERS, DAYS_PARAMETER], responses={200: OpenApiTypes.OBJECT, **ERRORS}, description="Forecast-derived agricultural advisories; not official PMD/government warnings.")
    def get(self, request):
        latitude, longitude, days = self.query(request, allow_days=True)
        return response.Response(WeatherService().get_alerts(latitude, longitude, days))
