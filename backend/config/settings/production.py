from .base import *
DEBUG = False
ALLOW_MOCK_PROVIDERS = False
if FIREBASE_AUTH_EMULATOR_HOST or FIREBASE_PROJECT_ID.startswith("demo-"):
    raise ValueError("Firebase Auth Emulator configuration is forbidden in production.")
if WEATHER_PROVIDER == "mock":
    raise ValueError("WEATHER_PROVIDER=mock is not allowed in production.")
SECURE_SSL_REDIRECT = env.bool("SECURE_SSL_REDIRECT", default=True)
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = "same-origin"
SECURE_HSTS_SECONDS = env.int("SECURE_HSTS_SECONDS", default=31536000)
SECURE_HSTS_INCLUDE_SUBDOMAINS = env.bool("SECURE_HSTS_INCLUDE_SUBDOMAINS",default=True)
SECURE_HSTS_PRELOAD = env.bool("SECURE_HSTS_PRELOAD",default=True)
