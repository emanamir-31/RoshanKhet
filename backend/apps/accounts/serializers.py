import logging

from django.db import transaction
from rest_framework import serializers
from .models import User
from common.image_validation import validate_image
from common.validators import validate_coordinates
from common.profile_validation import validate_name, validate_mobile, validate_location, phone_lookup_values

logger = logging.getLogger(__name__)


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ("public_id", "email", "email_verified", "is_active", "full_name", "phone", "role", "profile_image", "city", "district", "province", "country", "latitude", "longitude", "last_seen", "date_joined", "created_at", "updated_at")
        read_only_fields = ("public_id", "email", "email_verified", "is_active", "role", "last_seen", "date_joined", "created_at", "updated_at")

    def update(self, instance, validated_data):
        previous_image = instance.profile_image
        previous_name = previous_image.name
        previous_storage = previous_image.storage
        updated = super().update(instance, validated_data)
        if previous_name and previous_name != updated.profile_image.name:
            def delete_previous_image():
                try:
                    previous_storage.delete(previous_name)
                except Exception:
                    logger.exception("Unable to delete replaced profile image.")

            transaction.on_commit(delete_previous_image)
        return updated

    def validate_full_name(self, value):
        return validate_name(value)

    def validate_phone(self, value):
        normalized = validate_mobile(value)
        users = User.objects.filter(phone__in=phone_lookup_values(normalized))
        if self.instance:
            users = users.exclude(pk=self.instance.pk)
        if users.exists():
            raise serializers.ValidationError("This phone number is already in use.")
        return normalized

    def validate_profile_image(self, value):
        return validate_image(value)

    def validate(self, data):
        validate_location(data, self.instance)
        validate_coordinates(data.get("latitude", getattr(self.instance, "latitude", None)), data.get("longitude", getattr(self.instance, "longitude", None)))
        return data


class OnboardSerializer(serializers.Serializer):
    full_name = serializers.CharField(max_length=50)
    role = serializers.ChoiceField(choices=(User.Role.FARMER, User.Role.BUYER))
    phone = serializers.CharField(max_length=25)
    city = serializers.CharField(max_length=100)
    district = serializers.CharField(max_length=100)
    province = serializers.CharField(max_length=100)
    country = serializers.CharField(max_length=100, default="Pakistan")
    farm_name = serializers.CharField(max_length=150, required=False, allow_blank=True)
    farm_size = serializers.DecimalField(
        max_digits=12, decimal_places=2, min_value=0.01, max_value=1000000,
        required=False,
    )

    def validate_full_name(self, value):
        return validate_name(value)

    def validate_phone(self, value):
        return validate_mobile(value)

    def validate(self, data):
        validate_location(data, required=True)
        if data.get("farm_size") is not None and not data.get("farm_name", "").strip():
            raise serializers.ValidationError({"farm_name": "Enter a farm name when providing a farm size."})
        return data
