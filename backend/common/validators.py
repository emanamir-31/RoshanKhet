from rest_framework import serializers


def validate_coordinates(latitude, longitude):
    errors={}
    if latitude is not None and not -90 <= latitude <= 90: errors["latitude"]="Must be between -90 and 90."
    if longitude is not None and not -180 <= longitude <= 180: errors["longitude"]="Must be between -180 and 180."
    if errors: raise serializers.ValidationError(errors)
