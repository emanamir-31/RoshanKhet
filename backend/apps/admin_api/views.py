from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import generics, response, status, views
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema

from common.permissions import IsAdmin
from apps.accounts.models import User
from apps.accounts.serializers import UserSerializer
from apps.community.models import CommunityPost, PostComment
from apps.feedback.models import Feedback, Report
from apps.feedback.serializers import FeedbackSerializer, ReportSerializer
from apps.marketplace.models import Listing
from apps.marketplace.serializers import ListingSerializer
from .models import AdminAuditLog


def audit(request, action, target, metadata=None):
    AdminAuditLog.objects.create(actor=request.user,action=action,target_type=target._meta.label_lower,target_public_id=str(getattr(target,"public_id",target.pk)),metadata=metadata or {})


class AdminBase:
    permission_classes = [IsAdmin]


class Users(AdminBase, generics.ListAPIView):
    serializer_class = UserSerializer
    queryset = User.objects.all().order_by("-date_joined")
    filterset_fields = ("role", "is_active")
    search_fields = ("email", "first_name", "last_name")


class UserDetail(AdminBase, generics.RetrieveAPIView):
    serializer_class = UserSerializer
    queryset = User.objects.all()
    lookup_field = "public_id"


class UserState(AdminBase, views.APIView):
    active = False

    @extend_schema(request=None, responses=UserSerializer)
    def post(self, request, public_id):
        user = get_object_or_404(User, public_id=public_id)
        if not self.active and user == request.user:
            return response.Response({"detail": "Administrators cannot suspend their own account."}, status=status.HTTP_400_BAD_REQUEST)
        user.is_active = self.active
        user.save(update_fields=("is_active",))
        audit(request,"user.activated" if self.active else "user.suspended",user)
        return response.Response(UserSerializer(user).data)


class Activate(UserState):
    active = True


class PendingListings(AdminBase, generics.ListAPIView):
    serializer_class = ListingSerializer
    queryset = Listing.objects.filter(status="PENDING_APPROVAL").select_related("seller")


class ListingModerate(AdminBase, views.APIView):
    listing_status = "ACTIVE"

    @extend_schema(request=OpenApiTypes.OBJECT, responses=ListingSerializer)
    def post(self, request, public_id):
        item = get_object_or_404(Listing, public_id=public_id)
        if item.status != "PENDING_APPROVAL":
            return response.Response({"status": ["Only pending listings can be moderated."]}, status=400)
        item.status = self.listing_status
        item.rejection_reason = (request.data.get("rejection_reason") or request.data.get("reason", "")).strip() if self.listing_status == "REJECTED" else ""
        item.approved_by = request.user if self.listing_status == "ACTIVE" else None
        item.approved_at = timezone.now() if self.listing_status == "ACTIVE" else None
        if self.listing_status == "REJECTED" and not item.rejection_reason:
            return response.Response({"rejection_reason": ["This field is required."]}, status=400)
        item.save(update_fields=("status", "rejection_reason", "approved_by", "approved_at", "updated_at"))
        audit(request,"listing.approved" if self.listing_status=="ACTIVE" else "listing.rejected",item,{"reason":item.rejection_reason})
        return response.Response(ListingSerializer(item, context={"request": request}).data)


class Approve(ListingModerate):
    listing_status = "ACTIVE"


class Reject(ListingModerate):
    listing_status = "REJECTED"


class Reports(AdminBase, generics.ListAPIView):
    serializer_class = ReportSerializer
    queryset = Report.objects.select_related("reporter", "listing", "reported_user", "community_post").all()
    filterset_fields = ("status", "target_type")


class ReportDetail(AdminBase, generics.RetrieveAPIView):
    serializer_class = ReportSerializer
    queryset = Reports.queryset
    lookup_field = "public_id"


class ReportState(AdminBase, views.APIView):
    report_status = Report.Status.RESOLVED

    @extend_schema(request=OpenApiTypes.OBJECT, responses=ReportSerializer)
    def post(self, request, public_id):
        item = get_object_or_404(Report, public_id=public_id)
        item.status = self.report_status
        item.resolution_notes = request.data.get("resolution_notes", "").strip()
        item.reviewed_by = request.user
        item.resolved_at = None if self.report_status == Report.Status.UNDER_REVIEW else timezone.now()
        item.save(update_fields=("status", "resolution_notes", "reviewed_by", "resolved_at", "updated_at"))
        audit(request,f"report.{self.report_status.lower()}",item,{"resolution_notes":item.resolution_notes})
        return response.Response(ReportSerializer(item).data)


class ReviewReport(ReportState):
    report_status = Report.Status.UNDER_REVIEW


class RejectReport(ReportState):
    report_status = Report.Status.REJECTED


class FeedbackItems(AdminBase, generics.ListAPIView):
    serializer_class = FeedbackSerializer
    queryset = Feedback.objects.select_related("user", "resolved_by").all().order_by("-created_at")
    filterset_fields = ("status", "category")


class FeedbackItemDetail(AdminBase, generics.RetrieveAPIView):
    serializer_class = FeedbackSerializer
    queryset = FeedbackItems.queryset
    lookup_field = "public_id"


class FeedbackState(AdminBase, views.APIView):
    feedback_status = Feedback.Status.RESOLVED

    @extend_schema(request=OpenApiTypes.OBJECT, responses=FeedbackSerializer)
    def post(self, request, public_id):
        item = get_object_or_404(Feedback, public_id=public_id)
        item.status = self.feedback_status
        item.resolved_by = request.user
        item.resolved_at = timezone.now()
        item.save(update_fields=("status", "resolved_by", "resolved_at", "updated_at"))
        return response.Response(FeedbackSerializer(item).data)


class RejectFeedback(FeedbackState):
    feedback_status = Feedback.Status.REJECTED


class DeactivateCommunity(AdminBase, views.APIView):
    model = CommunityPost

    @extend_schema(request=None, responses=OpenApiTypes.OBJECT)
    def post(self, request, public_id):
        item = get_object_or_404(self.model, public_id=public_id)
        item.is_active = False
        item.save(update_fields=("is_active", "updated_at"))
        return response.Response({"public_id": item.public_id, "is_active": False})


class DeactivateComment(DeactivateCommunity):
    model = PostComment
