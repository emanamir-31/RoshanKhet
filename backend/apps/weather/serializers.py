import math

from rest_framework import serializers


class WeatherQuerySerializer(serializers.Serializer):
    lat = serializers.FloatField(min_value=-90, max_value=90, required=False)
    lon = serializers.FloatField(min_value=-180, max_value=180, required=False)
    latitude = serializers.FloatField(min_value=-90, max_value=90, required=False)
    longitude = serializers.FloatField(min_value=-180, max_value=180, required=False)
    farm = serializers.UUIDField(required=False)
    days = serializers.IntegerField(min_value=1, max_value=14, required=False)

    def validate(self, attrs):
        if "lat" in attrs or "lon" in attrs:
            if "latitude" in attrs or "longitude" in attrs:
                raise serializers.ValidationError({"coordinates": "Do not mix lat/lon with latitude/longitude."})
            if "lat" not in attrs or "lon" not in attrs:
                raise serializers.ValidationError({"coordinates": "lat and lon must be provided together."})
            attrs["latitude"] = attrs.pop("lat")
            attrs["longitude"] = attrs.pop("lon")
        for field in ("latitude", "longitude"):
            if field in attrs and not math.isfinite(attrs[field]):
                raise serializers.ValidationError({field: "Must be finite."})
        if ("latitude" in attrs) != ("longitude" in attrs):
            raise serializers.ValidationError({"coordinates": "Latitude and longitude must be provided together."})
        if "farm" in attrs and "latitude" in attrs:
            raise serializers.ValidationError({"coordinates": "Use either farm or latitude/longitude, not both."})
        return attrs
