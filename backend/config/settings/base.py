from pathlib import Path
import os
import environ
from django.core.exceptions import ImproperlyConfigured

SPECTACULAR_SETTINGS = {
    "TITLE": "Roshan Khet API",
    "DESCRIPTION": "Roshan Khet Backend API Documentation",
    "VERSION": "1.0.0",
    "SERVE_INCLUDE_SCHEMA": False,
}
BASE_DIR = Path(__file__).resolve().parents[2]
env = environ.Env(DEBUG=(bool, False))
environ.Env.read_env(BASE_DIR / ".env")
SECRET_KEY = env("DJANGO_SECRET_KEY",default=env("SECRET_KEY", default="unsafe-development-only-key-change-this-before-deploying"))
DEBUG = env.bool("DJANGO_DEBUG",default=env.bool("DEBUG", default=False))
ALLOWED_HOSTS = env.list("ALLOWED_HOSTS", default=["localhost", "127.0.0.1"])
INSTALLED_APPS = [
    "django.contrib.admin", "django.contrib.auth", "django.contrib.contenttypes",
    "django.contrib.sessions", "django.contrib.messages", "django.contrib.staticfiles",
    "rest_framework", "django_filters", "drf_spectacular", "corsheaders",
    "apps.accounts", "apps.farms", "apps.crops", "apps.recommendations",
    "apps.disease_detection", "apps.crop_health", "apps.market_prices",
    "apps.weather", "apps.notifications", "apps.profiles", "apps.marketplace", "apps.orders",
    "apps.payments", "apps.inventory", "apps.community", "apps.feedback", "apps.admin_api", "apps.dashboard",
]
MIDDLEWARE = ["django.middleware.security.SecurityMiddleware","corsheaders.middleware.CorsMiddleware", "django.contrib.sessions.middleware.SessionMiddleware", "django.middleware.common.CommonMiddleware", "django.middleware.csrf.CsrfViewMiddleware", "django.contrib.auth.middleware.AuthenticationMiddleware", "common.middleware.RequestContextMiddleware", "django.contrib.messages.middleware.MessageMiddleware", "django.middleware.clickjacking.XFrameOptionsMiddleware"]
ROOT_URLCONF = "config.urls"
TEMPLATES = [{"BACKEND": "django.template.backends.django.DjangoTemplates", "DIRS": [], "APP_DIRS": True, "OPTIONS": {"context_processors": ["django.template.context_processors.request", "django.contrib.auth.context_processors.auth", "django.contrib.messages.context_processors.messages"]}}]
WSGI_APPLICATION = "config.wsgi.application"
ASGI_APPLICATION = "config.asgi.application"
DATABASES = {"default": env.db("DATABASE_URL", default="postgresql://postgres:postgres@localhost:5432/roshan_khet")}
if DATABASES["default"]["ENGINE"] != "django.db.backends.postgresql":
    raise ImproperlyConfigured("Roshan Khet requires PostgreSQL; configure DATABASE_URL with a PostgreSQL URL.")
AUTH_PASSWORD_VALIDATORS = [{"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"}, {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"}, {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"}, {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"}]
LANGUAGE_CODE = "en-us"
TIME_ZONE = "Asia/Karachi"
USE_I18N = True
USE_TZ = True
STATIC_URL = "/static/"
STATIC_ROOT = Path(env("STATIC_ROOT", default=str(BASE_DIR / "staticfiles")))
MEDIA_URL = "/media/"
MEDIA_ROOT = Path(env("MEDIA_ROOT", default=str(BASE_DIR / "media")))
STORAGE_BACKEND=env("STORAGE_BACKEND",default="django.core.files.storage.FileSystemStorage")
STORAGES={"default":{"BACKEND":STORAGE_BACKEND},"staticfiles":{"BACKEND":"django.contrib.staticfiles.storage.StaticFilesStorage"}}
if STORAGE_BACKEND == "storages.backends.s3.S3Storage":
    STORAGES["default"]["OPTIONS"] = {
        "bucket_name": env("S3_BUCKET_NAME"),
        "access_key": env("S3_ACCESS_KEY_ID", default=None) or None,
        "secret_key": env("S3_SECRET_ACCESS_KEY", default=None) or None,
        "endpoint_url": env("S3_ENDPOINT_URL", default="") or env("AWS_ENDPOINT_URL_S3", default="") or None,
        "region_name": env("S3_REGION_NAME", default="") or env("AWS_REGION", default="") or None,
        # Custom S3 endpoints must also sign browser downloads with SigV4.
        # Botocore can otherwise downgrade presigned GETs to legacy SigV2.
        "signature_version": "s3v4",
        "addressing_style": env("S3_ADDRESSING_STYLE", default="path"),
        "default_acl": None,
        "querystring_auth": True,
        "querystring_expire": 3600,
        "file_overwrite": False,
    }
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"
AUTH_USER_MODEL = "accounts.User"
REST_FRAMEWORK = {"DEFAULT_AUTHENTICATION_CLASSES": ["common.authentication.FirebaseAuthentication"], "DEFAULT_PERMISSION_CLASSES": ["rest_framework.permissions.IsAuthenticated"], "DEFAULT_PAGINATION_CLASS": "common.pagination.StandardPagination", "PAGE_SIZE": 20, "DEFAULT_FILTER_BACKENDS": ["django_filters.rest_framework.DjangoFilterBackend"], "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema", "EXCEPTION_HANDLER": "common.exceptions.exception_handler", "DEFAULT_THROTTLE_CLASSES":["rest_framework.throttling.AnonRateThrottle","rest_framework.throttling.UserRateThrottle","rest_framework.throttling.ScopedRateThrottle"], "DEFAULT_THROTTLE_RATES":{"anon":env("THROTTLE_ANON_RATE",default="120/hour"),"user":env("THROTTLE_USER_RATE",default="1200/hour"),"disease_analysis":env("THROTTLE_DISEASE_RATE",default="30/hour"),"feedback":env("THROTTLE_FEEDBACK_RATE",default="20/hour")}}
SPECTACULAR_SETTINGS = {"TITLE": "Roshan Khet API", "VERSION": "1.0.0", "DESCRIPTION": "Backend API for Roshan Khet. Authenticate with a Firebase ID token: Authorization: Bearer <Firebase ID Token>.", "ENUM_NAME_OVERRIDES": {"SeverityEnum": "apps.disease_detection.models.DiseaseScan.Severity","UserRoleEnum":"apps.accounts.models.User.Role","OnboardingRoleEnum":["FARMER","BUYER"]}}
MAX_IMAGE_SIZE_MB = env.int("MAX_IMAGE_SIZE_MB", default=5)
DISEASE_IMAGE_MAX_SIZE_MB = env.int("DISEASE_IMAGE_MAX_SIZE_MB",default=MAX_IMAGE_SIZE_MB)
MARKETPLACE_IMAGE_MAX_SIZE_MB = env.int("MARKETPLACE_IMAGE_MAX_SIZE_MB",default=5)
WEATHER_PROVIDER = env("WEATHER_PROVIDER", default="open_meteo")
WEATHER_FALLBACK_PROVIDER = env("WEATHER_FALLBACK_PROVIDER", default="met_norway")
OPEN_METEO_BASE_URL = env("OPEN_METEO_BASE_URL", default="https://api.open-meteo.com/v1")
WEATHER_HTTP_TIMEOUT_SECONDS = env.float("WEATHER_HTTP_TIMEOUT_SECONDS", default=5.0)
WEATHER_HTTP_RETRIES = env.int("WEATHER_HTTP_RETRIES", default=1)
WEATHER_FORECAST_DAYS = env.int("WEATHER_FORECAST_DAYS", default=7)
WEATHER_CURRENT_CACHE_SECONDS = env.int("WEATHER_CURRENT_CACHE_SECONDS", default=600)
WEATHER_FORECAST_CACHE_SECONDS = env.int("WEATHER_FORECAST_CACHE_SECONDS", default=900)
WEATHER_HEAVY_RAIN_MM = env.float("WEATHER_HEAVY_RAIN_MM", default=25.0)
WEATHER_HIGH_TEMP_C = env.float("WEATHER_HIGH_TEMP_C", default=40.0)
WEATHER_LOW_TEMP_C = env.float("WEATHER_LOW_TEMP_C", default=2.0)
WEATHER_STRONG_WIND_KMH = env.float("WEATHER_STRONG_WIND_KMH", default=40.0)
AI_INFERENCE_PROVIDER = env("AI_INFERENCE_PROVIDER", default="tflite")
ALLOW_MOCK_PROVIDERS = env.bool("ALLOW_MOCK_PROVIDERS", default=DEBUG)
DISEASE_MODEL_PATH = env("DISEASE_MODEL_PATH", default=str(BASE_DIR / "models" / "disease" / "roshan_khet_mobilenetv3.tflite"))
DISEASE_CLASS_NAMES_PATH = env("DISEASE_CLASS_NAMES_PATH", default=str(BASE_DIR / "models" / "disease" / "class_names.json"))
DISEASE_MODEL_METADATA_PATH = env("DISEASE_MODEL_METADATA_PATH", default=str(BASE_DIR / "models" / "disease" / "metadata.json"))
DISEASE_MIN_CONFIDENCE = env.float("DISEASE_MIN_CONFIDENCE", default=0.50)
DISEASE_MIN_MARGIN = env.float("DISEASE_MIN_MARGIN", default=0.10)
WHEAT_VALIDATION_PROVIDER = env("WHEAT_VALIDATION_PROVIDER", default="unavailable")
GEMINI_API_KEY = env("GEMINI_API_KEY", default="")
GEMINI_WHEAT_MODEL = env("GEMINI_WHEAT_MODEL", default="gemini-3.5-flash-lite")
GEMINI_WHEAT_TIMEOUT_SECONDS = env.float("GEMINI_WHEAT_TIMEOUT_SECONDS", default=20.0)
CORS_ALLOWED_ORIGINS=env.list("CORS_ALLOWED_ORIGINS",default=[])
CORS_ALLOW_ALL_ORIGINS = env.bool("CORS_ALLOW_ALL_ORIGINS", default=DEBUG)
CSRF_TRUSTED_ORIGINS=env.list("CSRF_TRUSTED_ORIGINS",default=[])
FIREBASE_PROJECT_ID=env("FIREBASE_PROJECT_ID",default="roshan-khet")
FIREBASE_AUTH_EMULATOR_HOST=env("FIREBASE_AUTH_EMULATOR_HOST",default="")
FIREBASE_CREDENTIALS_PATH=env("FIREBASE_CREDENTIALS_PATH",default="")
FIREBASE_CREDENTIALS_JSON=env("FIREBASE_CREDENTIALS_JSON",default="")
FIREBASE_CHECK_REVOKED=env.bool("FIREBASE_CHECK_REVOKED",default=True)
FIREBASE_PUBLIC_CERT_VERIFICATION = False
AI_SERVICE_URL=env("AI_SERVICE_URL",default=""); AI_MODEL_VERSION=env("AI_MODEL_VERSION",default="1.0.0")
MANDI_PROVIDER=env("MANDI_PROVIDER",default="amis"); OTP_PROVIDER=env("OTP_PROVIDER",default="development"); PAYMENT_PROVIDER=env("PAYMENT_PROVIDER",default="mock")
PRICE_ALERT_DEFAULT_PERCENT_THRESHOLD=env.float("PRICE_ALERT_DEFAULT_PERCENT_THRESHOLD",default=5.0)
PUSH_PROVIDER=env("PUSH_PROVIDER",default="fcm")
EMAIL_BACKEND=env("EMAIL_BACKEND",default="django.core.mail.backends.console.EmailBackend")
EMAIL_HOST=env("EMAIL_HOST",default="")
EMAIL_PORT=env.int("EMAIL_PORT",default=587)
EMAIL_HOST_USER=env("EMAIL_HOST_USER",default="")
EMAIL_HOST_PASSWORD=env("EMAIL_HOST_PASSWORD",default="")
EMAIL_USE_TLS=env.bool("EMAIL_USE_TLS",default=True)
LOG_LEVEL=env("LOG_LEVEL",default="INFO")
LOGGING={"version":1,"disable_existing_loggers":False,"formatters":{"structured":{"format":"{asctime} {levelname} {name} {message}","style":"{"}},"handlers":{"console":{"class":"logging.StreamHandler","formatter":"structured"}},"loggers":{"api.request":{"handlers":["console"],"level":LOG_LEVEL,"propagate":False},"apps.disease_detection":{"handlers":["console"],"level":LOG_LEVEL,"propagate":False},"apps.market_prices":{"handlers":["console"],"level":LOG_LEVEL,"propagate":False},"django":{"handlers":["console"],"level":LOG_LEVEL,"propagate":False}}}
LOGGING["loggers"]["apps.notifications"] = {
    "handlers": ["console"], "level": LOG_LEVEL, "propagate": False,
}
