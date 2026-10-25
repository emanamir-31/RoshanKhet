from rest_framework import serializers
import re


def validate_coordinates(latitude, longitude):
    errors={}
    if latitude is not None and not -90 <= latitude <= 90: errors["latitude"]="Must be between -90 and 90."
    if longitude is not None and not -180 <= longitude <= 180: errors["longitude"]="Must be between -180 and 180."
    if errors: raise serializers.ValidationError(errors)


def normalize_phone(value, *, pakistani_mobile_only=False):
    """Normalize supported phone punctuation and canonicalize PK mobile input."""
    if value is None or not str(value).strip():
        return None
    phone = str(value).strip()
    compact = re.sub(r"[\s()-]", "", phone)
    if pakistani_mobile_only:
        if not re.fullmatch(r"(?:03\d{9}|\+923\d{9})", compact):
            raise serializers.ValidationError("Enter a valid Pakistani mobile number.")
        return "+92" + compact[1:] if compact.startswith("03") else compact
    if not re.fullmatch(r"\+?[0-9]{7,15}", compact):
        raise serializers.ValidationError("Enter a valid phone number (7-15 digits).")
    if compact.startswith("03") and len(compact) == 11:
        return "+92" + compact[1:]
    return compact


def normalize_required_text(value, *, field, max_length):
    text = value.strip()
    if not text:
        raise serializers.ValidationError(f"{field} is required.")
    if len(text) > max_length:
        raise serializers.ValidationError(f"Use at most {max_length} characters.")
    return text
