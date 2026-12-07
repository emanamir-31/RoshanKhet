from django.urls import path
from . import views
from .integrations import IntegrationStatus

urlpatterns = [
    path("integrations/", IntegrationStatus.as_view()),
    path("users/", views.Users.as_view()),
    path("users/create-admin/", views.CreateAdminView.as_view()),
    path("users/<uuid:public_id>/", views.UserDetail.as_view()),
    path("users/<uuid:public_id>/suspend/", views.UserState.as_view()),
    path("users/<uuid:public_id>/activate/", views.Activate.as_view()),
    path("users/<uuid:public_id>/demote-admin/", views.DemoteAdminView.as_view()),
    path("users/<uuid:public_id>/delete/", views.DeleteAdminView.as_view()),
    path("listings/pending/", views.PendingListings.as_view()),
    path("listings/<uuid:public_id>/approve/", views.Approve.as_view()),
    path("listings/<uuid:public_id>/reject/", views.Reject.as_view()),
    path("listings/<uuid:public_id>/delist/", views.DelistListing.as_view()),
    path("reports/", views.Reports.as_view()),
    path("reports/<uuid:public_id>/", views.ReportDetail.as_view()),
    path("reports/<uuid:public_id>/review/", views.ReviewReport.as_view()),
    path("reports/<uuid:public_id>/resolve/", views.ReportState.as_view()),
    path("reports/<uuid:public_id>/reject/", views.RejectReport.as_view()),
    path("feedback/", views.FeedbackItems.as_view()),
    path("feedback/<uuid:public_id>/", views.FeedbackItemDetail.as_view()),
    path("feedback/<uuid:public_id>/resolve/", views.FeedbackState.as_view()),
    path("feedback/<uuid:public_id>/reject/", views.RejectFeedback.as_view()),
    path("community/posts/<uuid:public_id>/deactivate/", views.DeactivateCommunity.as_view()),
    path("community/posts/<uuid:public_id>/activate/", views.ActivateCommunity.as_view()),
    path("community/comments/<uuid:public_id>/deactivate/", views.DeactivateComment.as_view()),
    path("community/comments/<uuid:public_id>/activate/", views.ActivateComment.as_view()),
    path("market-prices/<uuid:public_id>/toggle-active/", views.TogglePriceActive.as_view()),
    path("notifications/broadcast/", views.BroadcastNotification.as_view()),
    path("audit-logs/", views.AuditLogs.as_view()),
]

