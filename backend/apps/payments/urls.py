from django.urls import path
from .views import Initiate,ListPayments,Detail,Callback,Receipt
urlpatterns=[path("",ListPayments.as_view()),path("initiate/",Initiate.as_view()),path("<uuid:public_id>/receipt/",Receipt.as_view()),path("<uuid:public_id>/",Detail.as_view()),path("callback/<str:provider>/",Callback.as_view())]
