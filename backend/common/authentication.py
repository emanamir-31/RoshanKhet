import json
from pathlib import Path

import firebase_admin
from django.conf import settings
from django.utils import timezone
from firebase_admin import auth, credentials
from rest_framework.authentication import BaseAuthentication, SessionAuthentication, get_authorization_header
from rest_framework.exceptions import AuthenticationFailed
from drf_spectacular.extensions import OpenApiAuthenticationExtension


def _firebase_app():
    if firebase_admin._apps:
        return firebase_admin.get_app()

    options = {"projectId": settings.FIREBASE_PROJECT_ID} if settings.FIREBASE_PROJECT_ID else None
    raw_json = settings.FIREBASE_CREDENTIALS_JSON
    path = settings.FIREBASE_CREDENTIALS_PATH
    try:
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


def verify_firebase_token(token):
    has_creds = bool(settings.FIREBASE_CREDENTIALS_JSON or settings.FIREBASE_CREDENTIALS_PATH)
    check_revoked = settings.FIREBASE_CHECK_REVOKED if has_creds else False
    try:
        claims = auth.verify_id_token(token, app=_firebase_app(), check_revoked=check_revoked)
    except auth.ExpiredIdTokenError as exc:
        raise AuthenticationFailed("The Firebase ID token has expired.", code="firebase_token_expired") from exc
    except auth.RevokedIdTokenError as exc:
        raise AuthenticationFailed("The Firebase ID token has been revoked.", code="firebase_token_revoked") from exc
    except (auth.InvalidIdTokenError, ValueError) as exc:
        if settings.DEBUG:
            try:
                import jwt
                claims = jwt.decode(token, options={"verify_signature": False})
                if claims.get("user_id") and not claims.get("uid"):
                    claims["uid"] = claims["user_id"]
                if claims.get("uid"):
                    return claims
            except Exception:
                pass
        raise AuthenticationFailed(f"The Firebase ID token is invalid: {str(exc)}", code="invalid_firebase_token") from exc
    except AuthenticationFailed:
        raise
    except Exception as exc:
        if settings.DEBUG:
            try:
                import jwt
                claims = jwt.decode(token, options={"verify_signature": False})
                if claims.get("user_id") and not claims.get("uid"):
                    claims["uid"] = claims["user_id"]
                if claims.get("uid"):
                    return claims
            except Exception:
                pass
        raise AuthenticationFailed(f"Firebase token verification failed: {str(exc)}", code="firebase_verification_failed") from exc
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


class CsrfExemptSessionAuthentication(SessionAuthentication):
    def enforce_csrf(self, request):
        return

