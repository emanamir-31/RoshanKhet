import logging

from django.db import transaction

from apps.notifications.models import Notification, NotificationPreference
from .providers import get_push_provider

logger = logging.getLogger(__name__)


class NotificationService:
    preference_fields = {
        "ORDER": "order_notifications",
        "PAYMENT": "payment_notifications",
        "PRICE": "price_notifications",
        "DISEASE_ALERT": "disease_alert_notifications",
        "INVENTORY": "inventory_notifications",
        "COMMUNITY": "community_notifications",
        "WEATHER": "weather_notifications",
    }

    def __init__(self, provider=None):
        self.provider = provider

    def create_notification(self, user, notification_type, title, body, metadata=None, send_push=True):
        item = Notification.objects.create(
            user=user, type=notification_type, title=title, body=body, metadata=metadata or {},
        )
        preference, _ = NotificationPreference.objects.get_or_create(user=user)
        preference_field = self.preference_fields.get(notification_type, "push_enabled")
        if send_push and preference.push_enabled and getattr(preference, preference_field, True):
            def send_after_commit():
                try:
                    current = NotificationPreference.objects.get(user=user)
                    if not current.push_enabled or not getattr(current, preference_field, True):
                        return
                    # Keep free-text event metadata in the authenticated inbox.
                    routing_fields = {"order", "payment", "market", "commodity", "alert", "post", "status"}
                    payload = {
                        key: str(value) for key, value in (metadata or {}).items()
                        if key in routing_fields
                    }
                    payload.update(
                        notification_id=str(item.public_id), notification_type=notification_type,
                        recipient_uid=user.firebase_uid or "",
                    )
                    provider = self.provider if self.provider is not None else get_push_provider()
                    provider.send(user, title, body, payload)
                except Exception as exc:
                    # External push failures must not undo a committed order/payment.
                    logger.warning("push_notification_failed error_type=%s", type(exc).__name__)

            transaction.on_commit(send_after_commit)
        return item

    def create(self, user, title, body, type=Notification.Type.SYSTEM, data=None, send_push=True):
        return self.create_notification(user, type, title, body, data, send_push)

    def create_price_notification(self, user, title, body, metadata=None):
        return self.create_notification(user, Notification.Type.PRICE, title, body, metadata)

    def create_disease_alert(self, user, title, body, metadata=None):
        return self.create_notification(user, Notification.Type.DISEASE_ALERT, title, body, metadata)
