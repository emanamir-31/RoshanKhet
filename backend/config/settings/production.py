from .base import *
DEBUG = False
ALLOW_MOCK_PROVIDERS = False
if FIREBASE_AUTH_EMULATOR_HOST or FIREBASE_PROJECT_ID.startswith("demo-"):
    raise ValueError("Firebase Auth Emulator configuration is forbidden in production.")
if WEATHER_PROVIDER == "mock":
    raise ValueError("WEATHER_PROVIDER=mock is not allowed in production.")
CORS_ALLOW_ALL_ORIGINS = False
if (len(SECRET_KEY) < 50 or SECRET_KEY.startswith(("unsafe-development", "replace-with-"))
        or len(set(SECRET_KEY)) < 5):
    raise ImproperlyConfigured("Set DJANGO_SECRET_KEY to a unique random secret of at least 50 characters.")
if "*" in ALLOWED_HOSTS:
    raise ImproperlyConfigured("Production ALLOWED_HOSTS must contain explicit hostnames, not '*'.")
render_hostname = env("RENDER_EXTERNAL_HOSTNAME", default="")
if render_hostname and render_hostname not in ALLOWED_HOSTS:
    ALLOWED_HOSTS = [*ALLOWED_HOSTS, render_hostname]
for origin in [*CORS_ALLOWED_ORIGINS, *CSRF_TRUSTED_ORIGINS]:
    if not origin.startswith("https://") or "*" in origin:
        raise ImproperlyConfigured("Production CORS/CSRF origins must be explicit HTTPS origins.")
MIDDLEWARE = [*MIDDLEWARE]
MIDDLEWARE.insert(1, "whitenoise.middleware.WhiteNoiseMiddleware")
STORAGES = {**STORAGES, "staticfiles": {"BACKEND": "whitenoise.storage.CompressedManifestStaticFilesStorage"}}
DATABASES["default"]["CONN_MAX_AGE"] = env.int("DB_CONN_MAX_AGE", default=0)
DATABASES["default"]["CONN_HEALTH_CHECKS"] = True
DATABASES["default"]["DISABLE_SERVER_SIDE_CURSORS"] = True
if DATABASES["default"].get("HOST") not in ("localhost", "127.0.0.1", ""):
    DATABASES["default"].setdefault("OPTIONS", {}).setdefault("sslmode", "require")
    if DATABASES["default"]["OPTIONS"]["sslmode"] not in ("require", "verify-ca", "verify-full"):
        raise ImproperlyConfigured("Production remote database connections require TLS.")
SECURE_SSL_REDIRECT = env.bool("SECURE_SSL_REDIRECT", default=True)
SECURE_REDIRECT_EXEMPT = [r"^api/health/$", r"^api/health/ready/$"]
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = "same-origin"
SECURE_HSTS_SECONDS = env.int("SECURE_HSTS_SECONDS", default=31536000)
SECURE_HSTS_INCLUDE_SUBDOMAINS = env.bool("SECURE_HSTS_INCLUDE_SUBDOMAINS",default=True)
SECURE_HSTS_PRELOAD = env.bool("SECURE_HSTS_PRELOAD",default=True)
