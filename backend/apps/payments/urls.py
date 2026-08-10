from django.urls import path
from .views import Initiate,Detail,Callback
urlpatterns=[path("initiate/",Initiate.as_view()),path("<uuid:public_id>/",Detail.as_view()),path("callback/<str:provider>/",Callback.as_view())]
