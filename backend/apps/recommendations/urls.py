from django.urls import path
from .views import DiseaseList,DiseaseDetail
urlpatterns=[path("diseases/",DiseaseList.as_view()),path("diseases/<slug:slug>/",DiseaseDetail.as_view())]
