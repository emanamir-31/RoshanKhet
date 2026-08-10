from django.urls import path

from .views import FeedbackCreate, FeedbackDetail, MyFeedback, RatingDetail, RatingListCreate, RatingSummary, ReportListCreate

urlpatterns = [
    path("ratings/", RatingListCreate.as_view()),
    path("ratings/<uuid:public_id>/", RatingDetail.as_view()),
    path("ratings/users/<uuid:public_id>/summary/", RatingSummary.as_view()),
    path("", FeedbackCreate.as_view()),
    path("my-feedback/", MyFeedback.as_view()),
    path("<uuid:public_id>/", FeedbackDetail.as_view()),
    path("reports/", ReportListCreate.as_view()),
]
