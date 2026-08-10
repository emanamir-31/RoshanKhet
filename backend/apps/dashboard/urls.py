from django.urls import path

from .views import Community, Diseases, Listings, MandiRates, Orders, Overview, Payments, Reports, Users

urlpatterns = [
    path("overview/", Overview.as_view()),
    path("users/", Users.as_view()),
    path("listings/", Listings.as_view()),
    path("orders/", Orders.as_view()),
    path("payments/", Payments.as_view()),
    path("diseases/", Diseases.as_view()),
    path("mandi-rates/", MandiRates.as_view()),
    path("community/", Community.as_view()),
    path("reports/", Reports.as_view()),
]
