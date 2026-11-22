import re
from rest_framework import serializers
from .pakistan_locations import PAKISTAN_LOCATIONS


def validate_name(value):
    text = value.strip()
    letters = "".join(char for char in text.lower() if char.isalpha())
    if not 3 <= len(text) <= 50 or not all(char.isalpha() or char in " .'-" for char in text) or len(set(letters)) < 2:
        raise serializers.ValidationError("Enter a full name of 3-50 characters using letters, spaces, dots, apostrophes or hyphens.")
    return text


def validate_mobile(value):
    text = str(value or "").strip()
    if not re.fullmatch(r"(?:03[0-9]{9}|\+923[0-9]{9})", text):
        raise serializers.ValidationError("Enter a Pakistani mobile: 03XXXXXXXXX or +923XXXXXXXXX.")
    return "+92" + text[1:] if text.startswith("03") else text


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
