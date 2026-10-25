from rest_framework import serializers
from common.validators import normalize_phone, normalize_required_text
from apps.accounts.models import User
from apps.notifications.models import Notification
from .models import AdminAuditLog


class AuditLogSerializer(serializers.ModelSerializer):
    actor_email = serializers.ReadOnlyField(source="actor.email")
    actor_name = serializers.ReadOnlyField(source="actor.full_name")

    class Meta:
        model = AdminAuditLog
        fields = (
            "id",
            "public_id",
            "actor",
            "actor_email",
            "actor_name",
            "action",
            "target_type",
            "target_public_id",
            "metadata",
            "created_at",
        )


class AdminCreateSerializer(serializers.Serializer):
    email = serializers.EmailField(max_length=254)
    password = serializers.CharField(write_only=True, trim_whitespace=False, min_length=6)
    full_name = serializers.CharField(max_length=150)
    phone = serializers.CharField(max_length=30, required=False, allow_blank=True)
    city = serializers.CharField(max_length=100, required=False, allow_blank=True)

    def validate_email(self, value):
        return value.strip().lower()

    def validate_full_name(self, value):
        return normalize_required_text(value, field="Full name", max_length=150)

    def validate_phone(self, value):
        return normalize_phone(value)

    def validate_city(self, value):
        return value.strip()

    def validate(self, data):
        if "phone" in data:
            data["phone"] = normalize_phone(data["phone"])
        return data


class BroadcastNotificationSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=200)
    body = serializers.CharField()
    type = serializers.ChoiceField(choices=Notification.Type, default=Notification.Type.SYSTEM)
    target_role = serializers.ChoiceField(
        choices=("ALL", User.Role.FARMER, User.Role.BUYER, User.Role.EXPERT),
        default="ALL",
    )


class AdminReasonSerializer(serializers.Serializer):
    reason = serializers.CharField(max_length=2000, required=False, allow_blank=True)
    rejection_reason = serializers.CharField(max_length=2000, required=False, allow_blank=True)
    resolution_notes = serializers.CharField(max_length=2000, required=False, allow_blank=True)
