from django.urls import path
from .views import Current,Forecast,Alerts
urlpatterns=[path("current/",Current.as_view()),path("forecast/",Forecast.as_view()),path("alerts/",Alerts.as_view())]
