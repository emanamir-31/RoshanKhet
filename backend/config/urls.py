from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path

from drf_spectacular.views import (
    SpectacularAPIView,
    SpectacularSwaggerView,
    SpectacularRedocView,
)

from common.views import HealthView, ReadinessView


from django.views.generic import RedirectView


urlpatterns = [
    path("", RedirectView.as_view(url="/api/docs/", permanent=False)),
    path("admin/", admin.site.urls),

    # Health
    path("api/health/", HealthView.as_view()),
    path("api/health/ready/", ReadinessView.as_view()),

    # Core APIs
    path("api/accounts/", include("apps.accounts.urls")),
    path("api/profiles/", include("apps.profiles.urls")),
    path("api/farms/", include("apps.farms.urls")),
    path("api/crops/", include("apps.crops.urls")),

    # Crop / AI
    path(
        "api/disease-detection/",
        include("apps.disease_detection.urls"),
    ),
    path(
        "api/crop-health/",
        include("apps.crop_health.urls"),
    ),
    path(
        "api/recommendations/",
        include("apps.recommendations.urls"),
    ),

    # Market
    path(
        "api/market-prices/",
        include("apps.market_prices.urls"),
    ),
    path(
        "api/marketplace/",
        include("apps.marketplace.urls"),
    ),
    path(
        "api/orders/",
        include("apps.orders.urls"),
    ),
    path(
        "api/payments/",
        include("apps.payments.urls"),
    ),

    # Inventory / Weather
    path(
        "api/inventory/",
        include("apps.inventory.urls"),
    ),
    path(
        "api/weather/",
        include("apps.weather.urls"),
    ),

    # Communication
    path(
        "api/notifications/",
        include("apps.notifications.urls"),
    ),
    path(
        "api/community/",
        include("apps.community.urls"),
    ),
    path(
        "api/feedback/",
        include("apps.feedback.urls"),
    ),

    # Admin / Dashboard
    path(
        "api/admin/",
        include("apps.admin_api.urls"),
    ),
    path(
        "api/dashboard/",
        include("apps.dashboard.urls"),
    ),

    # OpenAPI raw schema
    path(
        "api/schema/",
        SpectacularAPIView.as_view(),
        name="schema",
    ),

    # Swagger UI
    path(
        "api/docs/",
        SpectacularSwaggerView.as_view(
            url_name="schema"
        ),
        name="swagger-ui",
    ),

    # Optional ReDoc
    path(
        "api/redoc/",
        SpectacularRedocView.as_view(
            url_name="schema"
        ),
        name="redoc",
    ),
]


if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT,
    )