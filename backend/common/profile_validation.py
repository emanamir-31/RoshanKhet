import re
from rest_framework import serializers
from .pakistan_locations import PAKISTAN_LOCATIONS


def validate_name(value):
    text = str(value or "").strip()
    words = text.split(" ")
    if not 2 <= len(text) <= 50 or not words or any(not word or not word.isalpha() for word in words):
        raise serializers.ValidationError("Name can only contain letters and single spaces (2-50 characters).")
    return text


def validate_mobile(value):
    text = str(value or "").strip()
    compact = re.sub(r"[\s()-]", "", text)
    if not re.fullmatch(r"\+?[0-9]+", compact) or not re.fullmatch(r"(?:03[0-9]{9}|\+923[0-9]{9})", compact):
        raise serializers.ValidationError("Enter a valid Pakistani mobile number (11 digits starting with 03).")
    return "0" + compact[3:] if compact.startswith("+92") else compact


def phone_lookup_values(canonical_phone):
    if not canonical_phone:
        return ()
    return (canonical_phone, "+92" + canonical_phone[1:])


def validate_gmail_email(value):
    text = str(value or "").strip().lower()
    parts = text.split("@")
    if len(parts) != 2 or parts[1] != "gmail.com":
        raise serializers.ValidationError("Please enter a Gmail address (example@gmail.com).")
    local = parts[0]
    if not 6 <= len(local) <= 30 or not re.fullmatch(r"[a-z0-9.]+", local) or local.startswith(".") or local.endswith(".") or ".." in local:
        raise serializers.ValidationError("Please enter a Gmail address (example@gmail.com).")
    return text


def validate_city(value):
    text = value.strip()
    letters = text.lower().replace(" ", "")
    if not 3 <= len(text) <= 100 or not re.fullmatch(r"[A-Za-z ]+", text) or len(set(letters)) < 2 or not re.search(r"[aeiou]", text, re.I) or any(len(word) >= 4 and any(word in row for row in ("qwertyuiop", "asdfghjkl", "zxcvbnm")) for word in text.lower().split()):
        raise serializers.ValidationError("Enter a valid city name using letters and spaces.")
    return text


def validate_location(data, instance=None, required=False):
    errors = {}
    province = data.get("province", getattr(instance, "province", "")).strip()
    if province in ("KP", "KPK"):
        province = "Khyber Pakhtunkhwa"
    district = data.get("district", getattr(instance, "district", "")).strip()
    if required or "province" in data or "district" in data:
        if province not in PAKISTAN_LOCATIONS:
            errors["province"] = "Select a valid province or territory."
        elif district not in PAKISTAN_LOCATIONS[province]:
            errors["district"] = "Select a district in the selected province."
        if not errors:
            data["province"], data["district"] = province, district
    if required or "city" in data:
        try:
            data["city"] = validate_city(data.get("city", ""))
        except serializers.ValidationError as exc:
            errors["city"] = exc.detail
    if "country" in data and data["country"].strip().lower() != "pakistan":
        errors["country"] = "Country must be Pakistan."
    if "country" in data:
        data["country"] = "Pakistan"
    if errors:
        raise serializers.ValidationError(errors)
    return data
