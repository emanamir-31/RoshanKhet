from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView
from common.views import HealthView, ReadinessView

urlpatterns = [path("admin/", admin.site.urls), path("api/health/", HealthView.as_view()), path("api/health/ready/", ReadinessView.as_view()), path("api/accounts/", include("apps.accounts.urls")), path("api/profiles/",include("apps.profiles.urls")), path("api/farms/", include("apps.farms.urls")), path("api/crops/", include("apps.crops.urls")), path("api/disease-detection/", include("apps.disease_detection.urls")), path("api/crop-health/", include("apps.crop_health.urls")), path("api/recommendations/", include("apps.recommendations.urls")), path("api/market-prices/", include("apps.market_prices.urls")),path("api/marketplace/",include("apps.marketplace.urls")),path("api/orders/",include("apps.orders.urls")),path("api/payments/",include("apps.payments.urls")),path("api/inventory/",include("apps.inventory.urls")), path("api/weather/", include("apps.weather.urls")), path("api/notifications/", include("apps.notifications.urls")),path("api/community/",include("apps.community.urls")),path("api/feedback/",include("apps.feedback.urls")),path("api/admin/",include("apps.admin_api.urls")), path("api/dashboard/", include("apps.dashboard.urls")), path("api/schema/", SpectacularAPIView.as_view(), name="schema"), path("api/docs/", SpectacularSwaggerView.as_view(url_name="schema"), name="docs")]
if settings.DEBUG: urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
