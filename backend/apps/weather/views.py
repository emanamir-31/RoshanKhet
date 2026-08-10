from rest_framework import response,serializers,views
from apps.farms.models import Farm
from .services import WeatherService
from drf_spectacular.utils import extend_schema
from drf_spectacular.types import OpenApiTypes
class CoordinateMixin:
    def coordinates(self,request):
        farm_id=request.query_params.get("farm")
        if farm_id:
            qs=Farm.objects.all() if request.user.role=="ADMIN" else Farm.objects.filter(owner=request.user)
            try: farm=qs.get(public_id=farm_id)
            except (Farm.DoesNotExist,ValueError): raise serializers.ValidationError({"farm":"Farm not found or not accessible."})
            lat,lon=farm.latitude,farm.longitude
        else: lat,lon=request.user.latitude,request.user.longitude
        if lat is None or lon is None: raise serializers.ValidationError({"coordinates":"Latitude and longitude are required on the user or selected farm."})
        return float(lat),float(lon)
class Current(CoordinateMixin,views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self,request): return response.Response(WeatherService().get_current_weather(*self.coordinates(request)))
class Forecast(CoordinateMixin,views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self,request): return response.Response(WeatherService().get_forecast(*self.coordinates(request)))
class Alerts(CoordinateMixin,views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self,request): return response.Response(WeatherService().get_alerts(*self.coordinates(request)))
