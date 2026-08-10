from pathlib import Path
from datetime import timedelta
import os
import environ

BASE_DIR = Path(__file__).resolve().parents[2]
env = environ.Env(DEBUG=(bool, False))
environ.Env.read_env(BASE_DIR / ".env")
SECRET_KEY = env("DJANGO_SECRET_KEY",default=env("SECRET_KEY", default="unsafe-development-only-key-change-this-before-deploying"))
DEBUG = env.bool("DJANGO_DEBUG",default=env.bool("DEBUG", default=False))
ALLOWED_HOSTS = env.list("ALLOWED_HOSTS", default=["localhost", "127.0.0.1"])
INSTALLED_APPS = [
    "django.contrib.admin", "django.contrib.auth", "django.contrib.contenttypes",
    "django.contrib.sessions", "django.contrib.messages", "django.contrib.staticfiles", "rest_framework_simplejwt.token_blacklist",
    "rest_framework", "django_filters", "drf_spectacular", "corsheaders",
    "apps.accounts", "apps.farms", "apps.crops", "apps.recommendations",
    "apps.disease_detection", "apps.crop_health", "apps.market_prices",
    "apps.weather", "apps.notifications", "apps.profiles", "apps.marketplace", "apps.orders",
    "apps.payments", "apps.inventory", "apps.community", "apps.feedback", "apps.admin_api", "apps.dashboard",
]
MIDDLEWARE = ["django.middleware.security.SecurityMiddleware","corsheaders.middleware.CorsMiddleware", "django.contrib.sessions.middleware.SessionMiddleware", "django.middleware.common.CommonMiddleware", "django.middleware.csrf.CsrfViewMiddleware", "django.contrib.auth.middleware.AuthenticationMiddleware", "django.contrib.messages.middleware.MessageMiddleware", "django.middleware.clickjacking.XFrameOptionsMiddleware"]
ROOT_URLCONF = "config.urls"
TEMPLATES = [{"BACKEND": "django.template.backends.django.DjangoTemplates", "DIRS": [], "APP_DIRS": True, "OPTIONS": {"context_processors": ["django.template.context_processors.request", "django.contrib.auth.context_processors.auth", "django.contrib.messages.context_processors.messages"]}}]
WSGI_APPLICATION = "config.wsgi.application"
ASGI_APPLICATION = "config.asgi.application"
DATABASES = {"default": env.db("DATABASE_URL", default="postgresql://postgres:postgres@localhost:5432/roshan_khet")}
AUTH_PASSWORD_VALIDATORS = [{"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"}, {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"}, {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"}, {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"}]
LANGUAGE_CODE = "en-us"
TIME_ZONE = "Asia/Karachi"
USE_I18N = True
USE_TZ = True
STATIC_URL = "static/"
MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"
AUTH_USER_MODEL = "accounts.User"
REST_FRAMEWORK = {"DEFAULT_AUTHENTICATION_CLASSES": ["rest_framework_simplejwt.authentication.JWTAuthentication"], "DEFAULT_PERMISSION_CLASSES": ["rest_framework.permissions.IsAuthenticated"], "DEFAULT_PAGINATION_CLASS": "common.pagination.StandardPagination", "PAGE_SIZE": 20, "DEFAULT_FILTER_BACKENDS": ["django_filters.rest_framework.DjangoFilterBackend"], "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema"}
SIMPLE_JWT = {"ACCESS_TOKEN_LIFETIME": timedelta(minutes=env.int("ACCESS_TOKEN_LIFETIME",default=30)), "REFRESH_TOKEN_LIFETIME": timedelta(days=env.int("REFRESH_TOKEN_LIFETIME",default=7)), "ROTATE_REFRESH_TOKENS":True,"BLACKLIST_AFTER_ROTATION":True}
SPECTACULAR_SETTINGS = {"TITLE": "Roshan Khet API", "VERSION": "1.0.0", "DESCRIPTION": "Backend API for Roshan Khet", "ENUM_NAME_OVERRIDES": {"SeverityEnum": "apps.disease_detection.models.DiseaseScan.Severity","UserRoleEnum":"apps.accounts.models.User.Role","RegistrationRoleEnum":["FARMER","BUYER"]}}
MAX_IMAGE_SIZE_MB = env.int("MAX_IMAGE_SIZE_MB", default=5)
DISEASE_IMAGE_MAX_SIZE_MB = env.int("DISEASE_IMAGE_MAX_SIZE_MB",default=MAX_IMAGE_SIZE_MB)
MARKETPLACE_IMAGE_MAX_SIZE_MB = env.int("MARKETPLACE_IMAGE_MAX_SIZE_MB",default=5)
WEATHER_API_KEY = env("WEATHER_API_KEY", default="")
WEATHER_PROVIDER = env("WEATHER_PROVIDER", default="mock")
AI_INFERENCE_PROVIDER = env("AI_INFERENCE_PROVIDER", default="mock")
CORS_ALLOWED_ORIGINS=env.list("CORS_ALLOWED_ORIGINS",default=[])
AI_SERVICE_URL=env("AI_SERVICE_URL",default=""); AI_MODEL_VERSION=env("AI_MODEL_VERSION",default="mock-v1")
MANDI_PROVIDER=env("MANDI_PROVIDER",default="unconfigured"); OTP_PROVIDER=env("OTP_PROVIDER",default="development"); PAYMENT_PROVIDER=env("PAYMENT_PROVIDER",default="mock")
PUSH_PROVIDER=env("PUSH_PROVIDER",default="mock")
