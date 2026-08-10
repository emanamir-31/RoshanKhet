from django.urls import path
from .views import MyProfile,Activity
urlpatterns=[path("me/",MyProfile.as_view()),path("me/activity/",Activity.as_view())]
