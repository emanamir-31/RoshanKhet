from rest_framework import serializers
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
