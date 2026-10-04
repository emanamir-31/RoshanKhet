from .base import *

# Development is intentionally served by Django's runserver, which only exposes
# app static files (including the admin CSS) while DEBUG is enabled. Production
# uses config.settings.production and keeps its environment-controlled setting.
DEBUG = True
ALLOW_MOCK_PROVIDERS = True
AI_INFERENCE_PROVIDER = env("AI_INFERENCE_PROVIDER", default="tflite")
# Local development can validate Firebase token signatures using Google's
# public certificates without a service-account key. Revocation checking calls
# an authenticated Firebase API and is retained in production.
FIREBASE_CHECK_REVOKED = env.bool("FIREBASE_CHECK_REVOKED", default=False)
FIREBASE_PUBLIC_CERT_VERIFICATION = env.bool(
    "FIREBASE_PUBLIC_CERT_VERIFICATION", default=True
)
# Explicit opt-in fallback for development/tests only; production always requires PostgreSQL.
if env("USE_SQLITE", default="False").lower() == "true":
    DATABASES = {"default": {"ENGINE": "django.db.backends.sqlite3", "NAME": BASE_DIR / "db.sqlite3"}}
