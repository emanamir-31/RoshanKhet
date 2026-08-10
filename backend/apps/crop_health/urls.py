from django.urls import path
from .views import LatestReport,GenerateReport,Heatmap,Statistics
urlpatterns=[path("<uuid:crop_public_id>/",LatestReport.as_view()),path("<uuid:crop_public_id>/generate/",GenerateReport.as_view()),path("<uuid:crop_public_id>/heatmap/",Heatmap.as_view()),path("<uuid:crop_public_id>/statistics/",Statistics.as_view())]
