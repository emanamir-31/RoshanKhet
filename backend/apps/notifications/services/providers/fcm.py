import json
import logging

from django.conf import settings
from firebase_admin import messaging

from apps.notifications.models import DeviceToken
from common.authentication import _firebase_app
from .base import PushNotificationProvider

logger = logging.getLogger(__name__)


class FCMProvider(PushNotificationProvider):
    name = "fcm"

    def send(self, user, title, body, data):
        result = {"provider": "fcm", "accepted": False, "delivered": False,
                  "success_count": 0, "failure_count": 0, "device_count": 0}
        # Emulator runs must never use a live Firebase messaging endpoint.
        if settings.FIREBASE_AUTH_EMULATOR_HOST or settings.FIREBASE_PROJECT_ID.startswith("demo-"):
            return {**result, "reason": "emulator_mode"}
        devices = list(DeviceToken.objects.filter(user=user, user__is_active=True, is_active=True).values_list("pk", "token"))
        if not devices:
            return {**result, "reason": "no_active_devices"}
        app = _firebase_app()
        if app.project_id != settings.FIREBASE_PROJECT_ID:
            raise ValueError("FCM project does not match the configured Firebase project.")
        payload = {}
        for key, value in (data or {}).items():
            key = str(key)
            if key in {"from", "message_type", "collapse_key"} or key.startswith(("google.", "gcm.")):
                continue
            payload[key] = value if isinstance(value, str) else json.dumps(value, default=str, separators=(",", ":"))
        for offset in range(0, len(devices), 500):
            # Recheck ownership/activation immediately before each send.
            batch = list(DeviceToken.objects.filter(pk__in=[pk for pk, _ in devices[offset:offset+500]], user=user, is_active=True).values_list("pk", "token"))
            if not batch:
                continue
            result["device_count"] += len(batch)
            message = messaging.MulticastMessage(
                tokens=[token for _, token in batch], data=payload,
                notification=messaging.Notification(title=title, body=body),
                android=messaging.AndroidConfig(priority="high", notification=messaging.AndroidNotification(
                    channel_id="roshan_khet_updates", icon="ic_stat_notification", sound="default")),
                apns=messaging.APNSConfig(payload=messaging.APNSPayload(aps=messaging.Aps(sound="default"))),
            )
            try:
                response = messaging.send_each_for_multicast(message, app=app)
            except Exception as exc:
                logger.warning("push_send_failed provider=fcm error_type=%s devices=%s", type(exc).__name__, len(batch))
                result["failure_count"] += len(batch)
                continue
            result["success_count"] += response.success_count
            result["failure_count"] += response.failure_count
            for (pk, token), item in zip(batch, response.responses):
                if not item.success and isinstance(item.exception, messaging.UnregisteredError):
                    DeviceToken.objects.filter(pk=pk, token=token, user=user, is_active=True).update(is_active=False)
        result["accepted"] = result["success_count"] > 0
        # An FCM acceptance is not proof the phone displayed the notification.
        logger.info("push_send_completed provider=fcm accepted=%s failed=%s", result["success_count"], result["failure_count"])
        return result
