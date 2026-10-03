from rest_framework import serializers
from django.db import IntegrityError, transaction
from .models import Notification,NotificationPreference,DeviceToken
class NotificationSerializer(serializers.ModelSerializer):
    notification_type=serializers.CharField(source="type",read_only=True)
    class Meta: model=Notification; fields=("public_id","notification_type","title","body","metadata","is_read","created_at"); read_only_fields=("public_id","notification_type","title","body","metadata","created_at")
class PreferenceSerializer(serializers.ModelSerializer):
    class Meta: model=NotificationPreference; fields=("order_notifications","payment_notifications","price_notifications","disease_alert_notifications","inventory_notifications","community_notifications","weather_notifications","push_enabled","updated_at"); read_only_fields=("updated_at",)
class DeviceTokenSerializer(serializers.ModelSerializer):
    token=serializers.CharField(write_only=True,max_length=512)
    class Meta: model=DeviceToken; fields=("public_id","token","platform","is_active","created_at","updated_at"); read_only_fields=("public_id","is_active","created_at","updated_at")
    @transaction.atomic
    def create(self,data):
        token=data["token"]
        try:
            item=DeviceToken.objects.select_for_update().get(token=token)
        except DeviceToken.DoesNotExist:
            try:
                with transaction.atomic():
                    return DeviceToken.objects.create(
                        token=token,
                        user=self.context["request"].user,
                        platform=data["platform"],
                        is_active=True,
                    )
            except IntegrityError:
                # Another request inserted this unique token concurrently.
                item=DeviceToken.objects.select_for_update().get(token=token)
        item.user=self.context["request"].user
        item.platform=data["platform"]
        item.is_active=True
        item.save(update_fields=("user","platform","is_active","updated_at"))
        return item
