from .base import PushNotificationProvider
from .mock import DeterministicMockPushProvider
from .fcm import FCMProvider


def get_push_provider():
    from django.conf import settings
    from django.core.exceptions import ImproperlyConfigured
    if settings.PUSH_PROVIDER == "fcm":
        return FCMProvider()
    if settings.PUSH_PROVIDER == "mock" and settings.ALLOW_MOCK_PROVIDERS:
        return DeterministicMockPushProvider()
    raise ImproperlyConfigured("Select PUSH_PROVIDER=fcm; mock push is development-only.")


__all__ = ("PushNotificationProvider", "DeterministicMockPushProvider", "FCMProvider", "get_push_provider")
