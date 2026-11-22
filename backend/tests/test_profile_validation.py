import pytest
from rest_framework import serializers

from apps.accounts.serializers import OnboardSerializer
from common.profile_validation import validate_name, validate_mobile, validate_city, validate_location
from common.pakistan_locations import PAKISTAN_LOCATIONS


@pytest.mark.parametrize("value", ["Ali Khan", "Dr. Ali", "O'Neil Khan", "Ali-Khan", "علی خان"])
def test_valid_name(value):
    assert validate_name(" " + value + " ") == value


@pytest.mark.parametrize("value", ["123", "aa", "aaaa", "a a a", "Ali123", "." * 10])
def test_invalid_name(value):
    with pytest.raises(serializers.ValidationError):
        validate_name(value)


@pytest.mark.parametrize("value", ["03001234567", "+923001234567"])
def test_mobile_is_canonical(value):
    assert validate_mobile(value) == "+923001234567"


@pytest.mark.parametrize("value", ["12345", "0300 1234567", "+924001234567", "", None])
def test_invalid_mobile(value):
    with pytest.raises(serializers.ValidationError):
        validate_mobile(value)


@pytest.mark.parametrize("value", ["123", "asdfgh", "aaaa", "bbbb", "Lahore1"])
def test_invalid_city(value):
    with pytest.raises(serializers.ValidationError):
        validate_city(value)


def test_location_membership_and_partial_update():
    assert len(PAKISTAN_LOCATIONS) == 7
    with pytest.raises(serializers.ValidationError):
        validate_location({"province": "Punjab", "district": "123"})
    with pytest.raises(serializers.ValidationError):
        validate_location({"province": "Sindh", "district": "Lahore"})
    class Existing:
        province, district = "Punjab", "Lahore"
    with pytest.raises(serializers.ValidationError):
        validate_location({"province": "Sindh"}, Existing())
    assert validate_location({"province": "KPK", "district": "Peshawar"})["province"] == "Khyber Pakhtunkhwa"


def payload():
    return dict(full_name="Ali Khan", role="FARMER", phone="03001234567",
                city="Lahore", district="Lahore", province="Punjab", country="Pakistan")


def test_onboarding_contract():
    serializer = OnboardSerializer(data=payload())
    assert serializer.is_valid(), serializer.errors
    assert serializer.validated_data["phone"] == "+923001234567"


@pytest.mark.parametrize("field,value", [
    ("full_name", "123"), ("phone", "12345"), ("role", ""),
    ("district", "123"), ("province", "random"), ("city", "asdfgh"),
    ("country", "Other"),
])
def test_onboarding_rejects_invalid_fields(field, value):
    data = payload()
    data[field] = value
    serializer = OnboardSerializer(data=data)
    assert not serializer.is_valid()
    assert field in serializer.errors


@pytest.mark.parametrize("field", ["role", "phone", "city", "district", "province"])
def test_onboarding_requires_fields(field):
    data = payload()
    del data[field]
    serializer = OnboardSerializer(data=data)
    assert not serializer.is_valid()
    assert field in serializer.errors
