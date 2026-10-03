from unittest.mock import patch

import pytest
from firebase_admin import auth as firebase_auth
from rest_framework.test import APIClient

from apps.accounts.models import User


pytestmark = pytest.mark.django_db


@pytest.fixture(autouse=True)
def use_mocked_admin_verifier(settings):
    # These unit tests mock Firebase Admin. The credential-free public-certificate
    # verifier used by the local server is exercised separately/integration-side.
    settings.FIREBASE_PUBLIC_CERT_VERIFICATION = False


def claims(uid="firebase-uid", email="farmer@example.com", verified=True):
    return {"uid": uid, "email": email, "email_verified": verified, "phone_number": "+923001234567"}


def bearer(token="valid-token"):
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
    return client


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_onboard_and_authenticate_with_valid_firebase_token(verify, app):
    verify.return_value = claims()
    client = bearer()
    result = client.post("/api/accounts/onboard/", {"full_name": "Farmer", "role": "FARMER"}, format="json")
    assert result.status_code == 201
    user = User.objects.get(firebase_uid="firebase-uid")
    assert user.email == "farmer@example.com" and not user.has_usable_password()
    assert client.get("/api/accounts/me/").status_code == 200


@patch("common.authentication._firebase_app", return_value=object())
@patch("common.authentication.auth.verify_id_token")
def test_invalid_and_expired_firebase_tokens_are_rejected(verify, app):
    verify.side_effect = firebase_auth.InvalidIdTokenError("bad token")
    assert bearer("bad").get("/api/accounts/me/").status_code == 401
    verify.side_effect = firebase_auth.ExpiredIdTokenError("expired", None)
    assert bearer("expired").get("/api/accounts/me/").status_code == 401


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
    assert bearer().post("/api/accounts/onboard/", {"full_name": "Hacker", "role": "ADMIN"}).status_code == 400
    User.objects.create_user(email="farmer@example.com", firebase_uid="different-uid", full_name="Existing")
    assert bearer().post("/api/accounts/onboard/", {"full_name": "Hacker", "role": "FARMER"}).status_code == 409


def test_unauthenticated_and_malformed_headers_are_rejected():
    assert APIClient().get("/api/accounts/me/").status_code == 401
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION="Basic abc")
    assert client.get("/api/accounts/me/").status_code == 401


def test_health_endpoints_are_public(client):
    assert client.get("/api/health/").status_code == 200
    assert client.get("/api/health/ready/").status_code == 200
