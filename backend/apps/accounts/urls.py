from django.urls import path
from .views import AdminLoginView, AdminLogoutView, ChangePasswordView, FirebaseAuthView, MeView, OnboardView

urlpatterns = [
    path("onboard/", OnboardView.as_view()),
    path("me/", MeView.as_view()),
    path("admin-login/", AdminLoginView.as_view()),
    path("admin-logout/", AdminLogoutView.as_view()),
    path("firebase-auth/", FirebaseAuthView.as_view()),
    path("change-password/", ChangePasswordView.as_view()),
]

