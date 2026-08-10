from django.urls import path
from .views import AnalyzeView,HistoryView,ScanDetailView
urlpatterns=[path("analyze/",AnalyzeView.as_view()),path("history/",HistoryView.as_view()),path("<uuid:public_id>/",ScanDetailView.as_view())]
