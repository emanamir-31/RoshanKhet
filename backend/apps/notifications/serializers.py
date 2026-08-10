from rest_framework import serializers
from .models import Notification,NotificationPreference,DeviceToken
class NotificationSerializer(serializers.ModelSerializer):
    notification_type=serializers.CharField(source="type",read_only=True)
    class Meta: model=Notification; fields=("public_id","notification_type","title","body","metadata","is_read","created_at"); read_only_fields=("public_id","notification_type","title","body","metadata","created_at")
class PreferenceSerializer(serializers.ModelSerializer):
    class Meta: model=NotificationPreference; fields=("order_notifications","payment_notifications","price_notifications","disease_alert_notifications","inventory_notifications","community_notifications","weather_notifications","push_enabled","updated_at"); read_only_fields=("updated_at",)
class DeviceTokenSerializer(serializers.ModelSerializer):
    token=serializers.CharField(write_only=True,max_length=512)
    class Meta: model=DeviceToken; fields=("public_id","token","platform","is_active","created_at","updated_at"); read_only_fields=("public_id","is_active","created_at","updated_at")
    def create(self,data):
        item,_=DeviceToken.objects.update_or_create(token=data["token"],defaults={"user":self.context["request"].user,"platform":data["platform"],"is_active":True}); return item
