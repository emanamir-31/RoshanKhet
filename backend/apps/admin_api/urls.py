from django.urls import path

from .views import (Activate, Approve, DeactivateComment, DeactivateCommunity,
                    FeedbackItemDetail, FeedbackItems, FeedbackState, PendingListings,
                    Reject, RejectFeedback, RejectReport, ReportDetail, Reports,
                    ReportState, ReviewReport, UserDetail, Users, UserState)

urlpatterns = [
    path("users/", Users.as_view()),
    path("users/<uuid:public_id>/", UserDetail.as_view()),
    path("users/<uuid:public_id>/suspend/", UserState.as_view()),
    path("users/<uuid:public_id>/activate/", Activate.as_view()),
    path("listings/pending/", PendingListings.as_view()),
    path("listings/<uuid:public_id>/approve/", Approve.as_view()),
    path("listings/<uuid:public_id>/reject/", Reject.as_view()),
    path("reports/", Reports.as_view()),
    path("reports/<uuid:public_id>/", ReportDetail.as_view()),
    path("reports/<uuid:public_id>/review/", ReviewReport.as_view()),
    path("reports/<uuid:public_id>/resolve/", ReportState.as_view()),
    path("reports/<uuid:public_id>/reject/", RejectReport.as_view()),
    path("feedback/", FeedbackItems.as_view()),
    path("feedback/<uuid:public_id>/", FeedbackItemDetail.as_view()),
    path("feedback/<uuid:public_id>/resolve/", FeedbackState.as_view()),
    path("feedback/<uuid:public_id>/reject/", RejectFeedback.as_view()),
    path("community/posts/<uuid:public_id>/deactivate/", DeactivateCommunity.as_view()),
    path("community/comments/<uuid:public_id>/deactivate/", DeactivateComment.as_view()),
]
