from rest_framework import serializers


class WeatherQuerySerializer(serializers.Serializer):
    latitude = serializers.FloatField(min_value=-90, max_value=90, required=False)
    longitude = serializers.FloatField(min_value=-180, max_value=180, required=False)
    farm = serializers.UUIDField(required=False)
    days = serializers.IntegerField(min_value=1, max_value=14, required=False)

    def validate(self, attrs):
        if ("latitude" in attrs) != ("longitude" in attrs):
            raise serializers.ValidationError({"coordinates": "Latitude and longitude must be provided together."})
        if "farm" in attrs and "latitude" in attrs:
            raise serializers.ValidationError({"coordinates": "Use either farm or latitude/longitude, not both."})
        return attrs
