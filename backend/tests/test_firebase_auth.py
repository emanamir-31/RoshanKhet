from unittest.mock import patch

import pytest
from firebase_admin import auth as firebase_auth
import firebase_admin
from rest_framework.test import APIClient

from apps.accounts.models import User


pytestmark = pytest.mark.django_db


@pytest.fixture(autouse=True)
def use_mocked_admin_verifier(settings):
    # These unit tests mock Firebase Admin. The credential-free public-certificate
    # verifier used by the local server is exercised separately/integration-side.
    settings.FIREBASE_PUBLIC_CERT_VERIFICATION = False


def claims(uid="firebase-uid", email="farmer@gmail.com", verified=True):
    return {"uid": uid, "email": email, "email_verified": verified, "phone_number": "+923001234567"}


def onboard_payload(**overrides):
    data = {"full_name": "Farmer", "role": "FARMER", "phone": "03001234567",
            "city": "Lahore", "district": "Lahore", "province": "Punjab", "country": "Pakistan"}
    data.update(overrides)
    return data


def bearer(token="valid-token"):
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
    return client


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_onboard_and_authenticate_with_valid_firebase_token(verify, app):
    verify.return_value = claims()
    client = bearer()
    result = client.post("/api/accounts/onboard/", onboard_payload(), format="json")
    assert result.status_code == 201
    user = User.objects.get(firebase_uid="firebase-uid")
    assert user.email == "farmer@gmail.com" and not user.has_usable_password()
    assert client.get("/api/accounts/me/").status_code == 200


@pytest.mark.parametrize("phone", ["03001234567", "+923001234567", "0300 123 4567"])
def test_onboard_normalizes_pakistani_mobile(phone):
    from unittest.mock import patch

    with patch("common.authentication._firebase_app", return_value=object()), patch(
        "common.authentication.auth.verify_id_token", return_value=claims()
    ):
        result = bearer().post(
            "/api/accounts/onboard/",
            onboard_payload(full_name="  علی خان  ", phone=phone),
            format="json",
        )
    assert result.status_code == 201
    assert User.objects.get(firebase_uid="firebase-uid").phone == "03001234567"


@pytest.mark.parametrize(
    "payload",
    [
        {"full_name": "   "},
        {"full_name": "Farmer", "phone": "0300123456"},
        {"full_name": "Farmer", "phone": "0300+1234567"},
        {"full_name": "Farmer", "phone": "+92 400 1234567"},
    ],
)
def test_onboard_rejects_blank_name_and_malformed_pakistani_mobile(payload):
    with patch("common.authentication._firebase_app", return_value=object()), patch(
        "common.authentication.auth.verify_id_token", return_value=claims()
    ):
        result = bearer().post("/api/accounts/onboard/", onboard_payload(**payload), format="json")
    assert result.status_code == 400


def test_onboarding_rejects_non_gmail_firebase_identity():
    with patch("common.authentication._firebase_app", return_value=object()), patch(
        "common.authentication.auth.verify_id_token", return_value=claims(email="farmer@example.com")
    ):
        result = bearer().post("/api/accounts/onboard/", onboard_payload(), format="json")
    assert result.status_code == 400
    assert "Gmail" in str(result.data)


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_invalid_and_expired_firebase_tokens_are_rejected(verify, app):
    verify.side_effect = firebase_auth.InvalidIdTokenError("bad token")
    assert bearer("bad").get("/api/accounts/me/").status_code == 401
    verify.side_effect = firebase_auth.ExpiredIdTokenError("expired", None)
    assert bearer("expired").get("/api/accounts/me/").status_code == 401


@patch("common.authentication._firebase_app", return_value="firebase-app")
@patch("common.authentication.auth.verify_id_token")
def test_revocation_setting_is_passed_to_firebase_verifier(verify, app, settings):
    settings.FIREBASE_CHECK_REVOKED = True
    verify.return_value = claims()
    assert bearer().get("/api/accounts/me/").status_code == 401
    verify.assert_called_with("valid-token", app="firebase-app", check_revoked=True)


@pytest.mark.parametrize(
    ("debug", "project_id"),
    [(False, "demo-roshankhet"), (True, "roshan-khet")],
)
def test_auth_emulator_rejected_outside_debug_demo_project(settings, debug, project_id):
    from common.authentication import _firebase_app

    settings.DEBUG = debug
    settings.FIREBASE_PROJECT_ID = project_id
    settings.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099"
    with pytest.raises(RuntimeError, match=r"demo-\* Firebase project ID"):
        _firebase_app()


def test_auth_emulator_does_not_load_service_account_credentials(settings):
    from common.authentication import _firebase_app

    settings.DEBUG = True
    settings.FIREBASE_PROJECT_ID = "demo-roshankhet"
    settings.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099"
    settings.FIREBASE_CREDENTIALS_PATH = "missing-exposed-key.json"
    settings.FIREBASE_CREDENTIALS_JSON = ""
    with patch.dict(firebase_admin._apps, {}, clear=True), patch(
        "common.authentication.firebase_admin.initialize_app", return_value=object()
    ) as initialize:
        _firebase_app()
    initialize.assert_called_once_with(options={"projectId": "demo-roshankhet"})


def test_production_settings_reject_auth_emulator_configuration(monkeypatch):
    import importlib
    import sys

    monkeypatch.setenv("DJANGO_SETTINGS_MODULE", "config.settings.production")
    monkeypatch.setenv("FIREBASE_AUTH_EMULATOR_HOST", "127.0.0.1:9099")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "demo-roshankhet")
    sys.modules.pop("config.settings.production", None)
    sys.modules.pop("config.settings.base", None)
    with pytest.raises(ValueError, match="Emulator configuration is forbidden"):
        importlib.import_module("config.settings.production")
    sys.modules.pop("config.settings.production", None)
    sys.modules.pop("config.settings.base", None)


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_unknown_user_must_onboard_and_suspended_user_is_rejected(verify, app):
    verify.return_value = claims()
    assert bearer().get("/api/accounts/me/").status_code == 401
    User.objects.create_user(email="farmer@example.com", firebase_uid="firebase-uid", full_name="Farmer", is_active=False)
    assert bearer().get("/api/accounts/me/").status_code == 401


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_onboarding_blocks_role_escalation_and_identity_conflicts(verify, app):
    verify.return_value = claims()
    assert bearer().post("/api/accounts/onboard/", onboard_payload(full_name="Hacker", role="ADMIN")).status_code == 400
    User.objects.create_user(email="farmer@gmail.com", firebase_uid="different-uid", full_name="Existing")
    assert bearer().post("/api/accounts/onboard/", onboard_payload(full_name="Hacker")).status_code == 409


def test_unauthenticated_and_malformed_headers_are_rejected():
    assert APIClient().get("/api/accounts/me/").status_code == 401
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION="Basic abc")
    assert client.get("/api/accounts/me/").status_code == 401


def test_health_endpoints_are_public(client):
    assert client.get("/api/health/").status_code == 200
    assert client.get("/api/health/ready/").status_code == 200
