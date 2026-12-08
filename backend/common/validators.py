from rest_framework import serializers
import re


def validate_coordinates(latitude, longitude):
    errors={}
    if latitude is not None and not -90 <= latitude <= 90: errors["latitude"]="Must be between -90 and 90."
    if longitude is not None and not -180 <= longitude <= 180: errors["longitude"]="Must be between -180 and 180."
    if errors: raise serializers.ValidationError(errors)


def normalize_phone(value, *, pakistani_mobile_only=True):
    """Validate and normalize Pakistani mobile input to local 03XXXXXXXXX form."""
    if value is None or not str(value).strip():
        return None
    from common.profile_validation import validate_mobile
    return validate_mobile(value)

def normalize_required_text(value, *, field, max_length):
    text = value.strip()
    if not text:
        raise serializers.ValidationError(f"{field} is required.")
    if len(text) > max_length:
        raise serializers.ValidationError(f"Use at most {max_length} characters.")
    return text
