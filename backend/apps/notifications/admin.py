from django.contrib import admin
from .models import Notification,NotificationPreference,DeviceToken
@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin): list_display=("title","user","type","is_read","created_at"); search_fields=("title","body","user__email"); list_filter=("type","is_read")
admin.site.register(NotificationPreference)
@admin.register(DeviceToken)
class DeviceTokenAdmin(admin.ModelAdmin): list_display=("public_id","user","platform","is_active","updated_at"); search_fields=("user__email",); list_filter=("platform","is_active"); readonly_fields=("public_id","token","created_at","updated_at")
