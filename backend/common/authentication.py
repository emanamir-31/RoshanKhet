import json
import base64
import logging
from pathlib import Path

import firebase_admin
from django.conf import settings
from django.utils import timezone
from firebase_admin import auth, credentials
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token as google_id_token
from rest_framework.authentication import (
    BaseAuthentication,
    get_authorization_header,
)
from rest_framework.exceptions import AuthenticationFailed
from drf_spectacular.extensions import OpenApiAuthenticationExtension


logger = logging.getLogger(__name__)


def _safe_token_metadata(token):
    """Decode non-secret JWT claims for diagnostics; never log the token."""
    try:
        payload = token.split(".")[1]
        payload += "=" * (-len(payload) % 4)
        claims = json.loads(base64.urlsafe_b64decode(payload).decode("utf-8"))
        return {
            "aud": claims.get("aud"),
            "iss": claims.get("iss"),
            "iat": claims.get("iat"),
            "exp": claims.get("exp"),
            "has_uid": bool(claims.get("sub") or claims.get("user_id")),
        }
    except Exception:
        return {"jwt_payload": "unreadable"}


def _firebase_app():
    emulator_host = settings.FIREBASE_AUTH_EMULATOR_HOST
    if emulator_host and (
        not settings.DEBUG or not settings.FIREBASE_PROJECT_ID.startswith("demo-")
    ):
        raise RuntimeError(
            "Firebase Auth Emulator requires DEBUG mode and a demo-* Firebase project ID."
        )
    if firebase_admin._apps:
        app = firebase_admin.get_app()
        if emulator_host and app.project_id != settings.FIREBASE_PROJECT_ID:
            raise RuntimeError("Firebase app project does not match the emulator project.")
        return app

    options = {"projectId": settings.FIREBASE_PROJECT_ID} if settings.FIREBASE_PROJECT_ID else None
    raw_json = settings.FIREBASE_CREDENTIALS_JSON
    path = settings.FIREBASE_CREDENTIALS_PATH
    try:
        if emulator_host:
            # The Admin SDK selects its emulator-only fake credential from
            # FIREBASE_AUTH_EMULATOR_HOST. Never load local/cloud credentials
            # for a demo project emulator run.
            return firebase_admin.initialize_app(options=options)
        if raw_json:
            credential = credentials.Certificate(json.loads(raw_json))
        elif path:
            credential_path = Path(path)
            if not credential_path.is_file() and hasattr(settings, "BASE_DIR"):
                credential_path = Path(settings.BASE_DIR) / path
            if not credential_path.is_file():
                raise RuntimeError(f"Firebase service account key file does not exist at '{path}'. Please place the JSON key file in backend directory and update FIREBASE_CREDENTIALS_PATH in backend/.env")
            credential = credentials.Certificate(str(credential_path))

        else:
            try:
                credential = credentials.ApplicationDefault()
            except Exception as exc:
                raise RuntimeError(
                    "Firebase Admin credentials are not configured. Provide FIREBASE_CREDENTIALS_JSON or FIREBASE_CREDENTIALS_PATH in backend/.env"
                ) from exc
        return firebase_admin.initialize_app(credential, options=options)
    except Exception as exc:
        if isinstance(exc, (AuthenticationFailed, RuntimeError)):
            raise
        raise AuthenticationFailed(f"Firebase initialization failed: {str(exc)}", code="firebase_not_configured") from exc



def extract_bearer_token(request):
    header = get_authorization_header(request).split()
    if not header:
        raise AuthenticationFailed("Firebase ID token is required.", code="authentication_required")
    if header[0].lower() != b"bearer" or len(header) != 2:
        raise AuthenticationFailed("Authorization must use 'Bearer <Firebase ID token>'.", code="invalid_authorization_header")
    try:
        return header[1].decode("utf-8")
    except UnicodeError as exc:
        raise AuthenticationFailed("The Firebase ID token is malformed.", code="invalid_firebase_token") from exc


_public_cert_request = None


def _verify_with_public_certs(token):
    global _public_cert_request
    if _public_cert_request is None:
        _public_cert_request = google_requests.Request()
    claims = google_id_token.verify_firebase_token(
        token,
        _public_cert_request,
        audience=settings.FIREBASE_PROJECT_ID or None,
    )
    if not isinstance(claims, dict):
        raise ValueError("Invalid Firebase token payload.")
    uid = claims.get("uid") or claims.get("user_id") or claims.get("sub")
    if uid:
        claims["uid"] = uid
    return claims


def verify_firebase_token(token):
    use_public_certs = (
        getattr(settings, "FIREBASE_PUBLIC_CERT_VERIFICATION", False)
        and settings.DEBUG
        and not settings.FIREBASE_AUTH_EMULATOR_HOST
        and not settings.FIREBASE_CREDENTIALS_JSON
        and not settings.FIREBASE_CREDENTIALS_PATH
    )
    try:
        if use_public_certs:
            claims = _verify_with_public_certs(token)
        else:
            claims = auth.verify_id_token(
                token,
                app=_firebase_app(),
                check_revoked=settings.FIREBASE_CHECK_REVOKED,
            )
    except auth.ExpiredIdTokenError as exc:
        raise AuthenticationFailed("The Firebase ID token has expired.", code="firebase_token_expired") from exc
    except auth.RevokedIdTokenError as exc:
        raise AuthenticationFailed("The Firebase ID token has been revoked.", code="firebase_token_revoked") from exc
    except (auth.InvalidIdTokenError, ValueError) as exc:
        if "expired" in str(exc).lower():
            raise AuthenticationFailed("The Firebase ID token has expired.", code="firebase_token_expired") from exc
        logger.warning(
            "Firebase rejected token: error=%s project=%s metadata=%s detail=%s",
            type(exc).__name__,
            settings.FIREBASE_PROJECT_ID,
            _safe_token_metadata(token),
            str(exc),
        )
        raise AuthenticationFailed("The Firebase ID token is invalid.", code="invalid_firebase_token") from exc
    except AuthenticationFailed:
        raise
    except Exception as exc:
        raise AuthenticationFailed("Firebase token verification failed.", code="firebase_verification_failed") from exc
    if not claims.get("uid"):
        raise AuthenticationFailed("The Firebase token has no UID.", code="invalid_firebase_token")
    return claims


class FirebaseAuthentication(BaseAuthentication):
    keyword = "Bearer"

    def authenticate(self, request):
        header = get_authorization_header(request)
        if not header:
            return None
        claims = verify_firebase_token(extract_bearer_token(request))
        from apps.accounts.models import User

        try:
            user = User.objects.get(firebase_uid=claims["uid"])
        except User.DoesNotExist as exc:
            raise AuthenticationFailed(
                "No local account exists for this Firebase user. Complete onboarding first.",
                code="firebase_user_not_onboarded",
            ) from exc
        if not user.is_active:
            raise AuthenticationFailed("This account is suspended.", code="account_suspended")
        now = timezone.now()
        if user.last_seen is None or (now - user.last_seen).total_seconds() >= 300:
            User.objects.filter(pk=user.pk).update(last_seen=now)
            user.last_seen = now
        return user, claims

    def authenticate_header(self, request):
        return self.keyword


class FirebaseAuthenticationScheme(OpenApiAuthenticationExtension):
    target_class = "common.authentication.FirebaseAuthentication"
    name = "firebaseAuth"

    def get_security_definition(self, auto_schema):
        return {
            "type": "http",
            "scheme": "bearer",
            "bearerFormat": "Firebase ID Token",
            "description": "Firebase ID token issued by the configured Firebase project.",
        }

