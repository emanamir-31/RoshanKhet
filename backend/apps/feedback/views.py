from django.shortcuts import get_object_or_404
from rest_framework import generics, response, views
from drf_spectacular.utils import extend_schema

from apps.accounts.models import User
from .models import Feedback, MarketplaceRating, Report
from .serializers import FeedbackSerializer, RatingSerializer, RatingSummarySerializer, ReportSerializer


class RatingListCreate(generics.ListCreateAPIView):
    serializer_class = RatingSerializer
    queryset = MarketplaceRating.objects.select_related("order", "reviewer", "reviewed_user").order_by("-created_at")


class RatingDetail(generics.RetrieveAPIView):
    serializer_class = RatingSerializer
    queryset = MarketplaceRating.objects.select_related("order", "reviewer", "reviewed_user")
    lookup_field = "public_id"


class RatingSummary(views.APIView):
    @extend_schema(responses=RatingSummarySerializer)
    def get(self, request, public_id):
        user = get_object_or_404(User, public_id=public_id)
        return response.Response(RatingSummarySerializer.for_user(user))


class FeedbackCreate(generics.CreateAPIView):
    throttle_scope = "feedback"
    serializer_class = FeedbackSerializer

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class MyFeedback(generics.ListAPIView):
    serializer_class = FeedbackSerializer

    def get_queryset(self):
        return Feedback.objects.none() if getattr(self, "swagger_fake_view", False) else Feedback.objects.filter(user=self.request.user).order_by("-created_at")


class FeedbackDetail(generics.RetrieveAPIView):
    serializer_class = FeedbackSerializer
    lookup_field = "public_id"

    def get_queryset(self):
        return Feedback.objects.none() if getattr(self, "swagger_fake_view", False) else Feedback.objects.filter(user=self.request.user)


class ReportListCreate(generics.ListCreateAPIView):
    throttle_scope = "feedback"
    serializer_class = ReportSerializer

    def get_queryset(self):
        if getattr(self, "swagger_fake_view", False):
            return Report.objects.none()
        return Report.objects.filter(reporter=self.request.user).select_related("listing", "reported_user", "community_post")

    def perform_create(self, serializer):
        serializer.save(reporter=self.request.user)
