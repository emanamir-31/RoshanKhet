import uuid
from django.conf import settings
from django.db import models
class Notification(models.Model):
    class Type(models.TextChoices): ORDER="ORDER","Order"; PAYMENT="PAYMENT","Payment"; PRICE="PRICE","Price"; DISEASE_ALERT="DISEASE_ALERT","Disease alert"; INVENTORY="INVENTORY","Inventory"; COMMUNITY="COMMUNITY","Community"; WEATHER="WEATHER","Weather"; SYSTEM="SYSTEM","System"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); user=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="notifications"); type=models.CharField(max_length=20,choices=Type); title=models.CharField(max_length=200); body=models.TextField(); metadata=models.JSONField(default=dict,blank=True); is_read=models.BooleanField(default=False); created_at=models.DateTimeField(auto_now_add=True)
    class Meta: ordering=("-created_at",); indexes=[models.Index(fields=("user","is_read","created_at"),name="notification_user_read_idx")]
class NotificationPreference(models.Model):
    user=models.OneToOneField(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="notification_preferences"); order_notifications=models.BooleanField(default=True); payment_notifications=models.BooleanField(default=True); price_notifications=models.BooleanField(default=True); disease_alert_notifications=models.BooleanField(default=True); inventory_notifications=models.BooleanField(default=True); community_notifications=models.BooleanField(default=True); weather_notifications=models.BooleanField(default=True); push_enabled=models.BooleanField(default=True); updated_at=models.DateTimeField(auto_now=True)
class DeviceToken(models.Model):
    class Platform(models.TextChoices): ANDROID="ANDROID","Android"; IOS="IOS","iOS"; WEB="WEB","Web"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); user=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="push_devices"); token=models.CharField(max_length=512,unique=True); platform=models.CharField(max_length=10,choices=Platform); is_active=models.BooleanField(default=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    class Meta: indexes=[models.Index(fields=("user","is_active"),name="device_user_active_idx")]
