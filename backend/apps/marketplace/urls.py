from rest_framework.routers import DefaultRouter
from .views import ListingViewSet
from django.urls import path
from .views import MyListings
router=DefaultRouter(); router.register("listings",ListingViewSet,basename="listing"); urlpatterns=[path("my-listings/",MyListings.as_view())]+router.urls
