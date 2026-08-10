from apps.notifications.models import Notification,NotificationPreference
from .providers import DeterministicMockPushProvider
class NotificationService:
    preference_fields={"ORDER":"order_notifications","PAYMENT":"payment_notifications","PRICE":"price_notifications","DISEASE_ALERT":"disease_alert_notifications","INVENTORY":"inventory_notifications","COMMUNITY":"community_notifications","WEATHER":"weather_notifications"}
    def __init__(self,provider=None): self.provider=provider or DeterministicMockPushProvider()
    def create_notification(self,user,notification_type,title,body,metadata=None,send_push=True):
        item=Notification.objects.create(user=user,type=notification_type,title=title,body=body,metadata=metadata or {})
        preference,_=NotificationPreference.objects.get_or_create(user=user); enabled=getattr(preference,self.preference_fields.get(notification_type,"push_enabled"),True)
        if send_push and preference.push_enabled and enabled:
            try: self.provider.send(user,title,body,metadata or {})
            except Exception: pass  # Push is best-effort and must never invalidate the business event.
        return item
    def create(self,user,title,body,type=Notification.Type.SYSTEM,data=None,send_push=True): return self.create_notification(user,type,title,body,data,send_push)
    def create_price_notification(self,user,title,body,metadata=None): return self.create_notification(user,Notification.Type.PRICE,title,body,metadata)
    def create_disease_alert(self,user,title,body,metadata=None): return self.create_notification(user,Notification.Type.DISEASE_ALERT,title,body,metadata)
