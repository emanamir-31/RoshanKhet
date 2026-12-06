from types import SimpleNamespace
from unittest.mock import Mock

import pytest
from django.db import transaction
from firebase_admin import messaging

from apps.accounts.models import User
from apps.notifications.models import DeviceToken, Notification, NotificationPreference
from apps.notifications.services import NotificationService
from apps.notifications.services.providers import get_push_provider
from apps.notifications.services.providers import fcm

pytestmark = pytest.mark.django_db


@pytest.fixture
def owner():
    return User.objects.create_user(email="push@example.com", firebase_uid="firebase-farmer", full_name="Farmer")


@pytest.fixture
def sender(settings, monkeypatch):
    settings.FIREBASE_AUTH_EMULATOR_HOST = ""
    settings.FIREBASE_PROJECT_ID = "test-production-project"
    monkeypatch.setattr(fcm, "_firebase_app", lambda: SimpleNamespace(project_id=settings.FIREBASE_PROJECT_ID))
    def accepted(message, **kwargs):
        return SimpleNamespace(success_count=len(message.tokens), failure_count=0,
                               responses=[SimpleNamespace(success=True, exception=None) for _ in message.tokens])
    mock = Mock(side_effect=accepted)
    monkeypatch.setattr(fcm.messaging, "send_each_for_multicast", mock)
    return mock


def device(owner, token="test-token", **kwargs):
    return DeviceToken.objects.create(user=owner, token=token, platform="ANDROID", **kwargs)


def test_only_active_devices_of_recipient_are_sent(owner, sender):
    device(owner)
    device(owner, "inactive", is_active=False)
    other = User.objects.create_user(email="other@example.com", full_name="Other")
    device(other, "other-user")
    result = fcm.FCMProvider().send(owner, "Order", "Updated", {"count": 2, "google.reserved": "ignored"})
    message = sender.call_args.args[0]
    assert message.tokens == ["test-token"]
    assert message.data == {"count": "2"}
    assert message.notification.title == "Order"
    assert message.android.notification.channel_id == "roshan_khet_updates"
    assert message.android.notification.icon == "ic_stat_notification"
    assert result["accepted"] and not result["delivered"]
    assert result["device_count"] == 1


def test_batches_stay_within_fcm_limit(owner, sender):
    DeviceToken.objects.bulk_create([DeviceToken(user=owner, token=f"token-{n}", platform="ANDROID") for n in range(501)])
    result = fcm.FCMProvider().send(owner, "Title", "Body", {})
    assert [len(call.args[0].tokens) for call in sender.call_args_list] == [500, 1]
    assert result["success_count"] == 501


def test_only_unregistered_tokens_are_deactivated(owner, sender):
    expired, transient = device(owner, "expired"), device(owner, "transient")
    def reject(message, **kwargs):
        responses = [SimpleNamespace(success=False, exception=messaging.UnregisteredError("expired")
                     if token == "expired" else RuntimeError("temporary")) for token in message.tokens]
        return SimpleNamespace(success_count=0, failure_count=2, responses=responses)
    sender.side_effect = reject
    result = fcm.FCMProvider().send(owner, "Title", "Body", {})
    expired.refresh_from_db(); transient.refresh_from_db()
    assert not expired.is_active and transient.is_active
    assert result["failure_count"] == 2 and not result["accepted"]


def test_transport_failure_preserves_tokens_and_does_not_leak_secrets(owner, sender, caplog):
    token = device(owner, "private-token")
    sender.side_effect = RuntimeError("private-token secret-credential")
    result = fcm.FCMProvider().send(owner, "Title", "Body", {})
    token.refresh_from_db()
    assert token.is_active and result["failure_count"] == 1
    assert "private-token" not in caplog.text and "secret-credential" not in caplog.text


@pytest.mark.parametrize("mode", ["emulator", "demo", "no_devices", "inactive_user"])
def test_disabled_contexts_never_call_fcm(owner, sender, settings, mode):
    if mode != "no_devices": device(owner)
    if mode == "emulator": settings.FIREBASE_AUTH_EMULATOR_HOST = "localhost:9099"
    if mode == "demo": settings.FIREBASE_PROJECT_ID = "demo-test"
    if mode == "inactive_user":
        owner.is_active = False
        owner.save(update_fields=["is_active"])
    assert not fcm.FCMProvider().send(owner, "Title", "Body", {})["accepted"]
    sender.assert_not_called()


def test_project_mismatch_never_sends(owner, sender, monkeypatch):
    device(owner)
    monkeypatch.setattr(fcm, "_firebase_app", lambda: SimpleNamespace(project_id="wrong-project"))
    with pytest.raises(ValueError, match="project"):
        fcm.FCMProvider().send(owner, "Title", "Body", {})
    sender.assert_not_called()


def test_notification_sends_after_commit_with_minimal_metadata(owner, django_capture_on_commit_callbacks):
    provider = Mock()
    with django_capture_on_commit_callbacks(execute=True):
        item = NotificationService(provider).create_notification(owner, "ORDER", "New order", "Body", {"order": "order-id", "private_note": "secret"})
        provider.send.assert_not_called()
    provider.send.assert_called_once_with(owner, "New order", "Body", {
        "order": "order-id", "notification_id": str(item.public_id),
        "notification_type": "ORDER", "recipient_uid": "firebase-farmer"})


def test_rollback_never_sends(owner, django_capture_on_commit_callbacks):
    provider = Mock()
    with django_capture_on_commit_callbacks(execute=True):
        with pytest.raises(RuntimeError), transaction.atomic():
            NotificationService(provider).create_notification(owner, "ORDER", "Rollback", "Body")
            raise RuntimeError("rollback")
    provider.send.assert_not_called()
    assert not Notification.objects.filter(title="Rollback").exists()


@pytest.mark.parametrize("disabled", ["push_enabled", "order_notifications", "send_push", "changed_before_commit"])
def test_preferences_and_opt_out_preserve_inbox_without_push(owner, disabled, django_capture_on_commit_callbacks):
    preference = NotificationPreference.objects.create(user=owner)
    if disabled in {"push_enabled", "order_notifications"}:
        setattr(preference, disabled, False); preference.save()
    provider = Mock()
    with django_capture_on_commit_callbacks(execute=True):
        item = NotificationService(provider).create_notification(owner, "ORDER", "Saved", "Body", send_push=disabled != "send_push")
        if disabled == "changed_before_commit":
            preference.push_enabled = False; preference.save()
    assert Notification.objects.filter(pk=item.pk).exists()
    provider.send.assert_not_called()


def test_push_failure_does_not_lose_inbox(owner, django_capture_on_commit_callbacks):
    provider = Mock()
    provider.send.side_effect = RuntimeError("unavailable")
    with django_capture_on_commit_callbacks(execute=True):
        item = NotificationService(provider).create_notification(owner, "SYSTEM", "Saved", "Body")
    provider.send.assert_called_once()
    assert Notification.objects.filter(pk=item.pk).exists()


def test_configured_provider_and_mock_guard(settings):
    from django.core.exceptions import ImproperlyConfigured
    settings.PUSH_PROVIDER = "fcm"
    assert isinstance(get_push_provider(), fcm.FCMProvider)
    settings.PUSH_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = False
    with pytest.raises(ImproperlyConfigured): get_push_provider()
    settings.ALLOW_MOCK_PROVIDERS = True
    assert get_push_provider().name == "mock"
