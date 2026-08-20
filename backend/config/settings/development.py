from .base import *

# Development is intentionally served by Django's runserver, which only exposes
# app static files (including the admin CSS) while DEBUG is enabled. Production
# uses config.settings.production and keeps its environment-controlled setting.
DEBUG = True
ALLOW_MOCK_PROVIDERS = True
# Explicit opt-in fallback for development/tests only; production always requires PostgreSQL.
if env("USE_SQLITE", default="False").lower() == "true":
    DATABASES = {"default": {"ENGINE": "django.db.backends.sqlite3", "NAME": BASE_DIR / "db.sqlite3"}}
