from .base import *
DEBUG = env.bool("DEBUG", default=True)
# Explicit opt-in fallback for development/tests only; production always requires PostgreSQL.
if env("USE_SQLITE", default="False").lower() == "true":
    DATABASES = {"default": {"ENGINE": "django.db.backends.sqlite3", "NAME": BASE_DIR / "db.sqlite3"}}
