from django.urls import path
from .views import MeView, OnboardView
urlpatterns=[path("onboard/",OnboardView.as_view()),path("me/",MeView.as_view())]
