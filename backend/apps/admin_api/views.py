from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import generics, response, status, views
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema

from common.permissions import IsAdmin, IsSuperAdmin
from apps.accounts.models import User
from apps.accounts.serializers import UserSerializer
from apps.community.models import CommunityPost, PostComment
from apps.feedback.models import Feedback, Report
from apps.feedback.serializers import FeedbackSerializer, ReportSerializer
from apps.marketplace.models import Listing
from apps.marketplace.serializers import ListingSerializer
from .models import AdminAuditLog
from .serializers import AdminCreateSerializer, AdminReasonSerializer, AuditLogSerializer, BroadcastNotificationSerializer


def audit(request, action, target, metadata=None):
    AdminAuditLog.objects.create(actor=request.user,action=action,target_type=target._meta.label_lower,target_public_id=str(getattr(target,"public_id",target.pk)),metadata=metadata or {})



class AdminBase:
    permission_classes = [IsAdmin]


class SuperAdminBase:
    permission_classes = [IsSuperAdmin]


import logging
logger = logging.getLogger(__name__)


def fetch_firebase_auth_users():
    """
    Retrieves registered users from Firebase Authentication using Firebase Admin SDK.
    Returns (fb_users_dict, error_string).
    Does NOT silently pass on errors. Logs the exact error securely and returns error context if retrieval fails.
    """
    fb_users = {}
    try:
        from common.authentication import _firebase_app
        from firebase_admin import auth as fb_auth
        app = _firebase_app()
        page = fb_auth.list_users(app=app)
        while page:
            for u in page.users:
                if u.email:
                    clean_email = u.email.strip().lower()
                    created_ts = None
                    if getattr(u, "user_metadata", None) and getattr(u.user_metadata, "creation_timestamp", None):
                        created_ts = u.user_metadata.creation_timestamp
                    fb_users[clean_email] = {
                        "uid": u.uid,
                        "email": u.email,
                        "email_verified": bool(getattr(u, "email_verified", False)),
                        "disabled": bool(getattr(u, "disabled", False)),
                        "display_name": getattr(u, "display_name", "") or "",
                        "creation_timestamp": created_ts,
                    }
            page = page.get_next_page()
        return fb_users, None
    except Exception as exc:
        err_msg = str(exc)
        logger.error("Failed to fetch registered users from Firebase Authentication: %s", err_msg)
        return None, err_msg


class Users(AdminBase, views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        fb_users, fb_error = fetch_firebase_auth_users()
        if fb_error:
            return response.Response({
                "detail": f"Failed to retrieve user directory from Firebase Authentication: {fb_error}",
                "code": "firebase_fetch_failed"
            }, status=status.HTTP_502_BAD_GATEWAY)

        db_users = list(User.objects.all().order_by("-date_joined"))
        db_map = {}
        for u in db_users:
            clean_email = u.email.strip().lower()
            if clean_email not in db_map:
                db_map[clean_email] = u

        all_firebase_records = []
        matched_users = []
        unmatched_firebase_users = []
        processed_emails = set()

        # Iterate through all Firebase Auth records
        for fb_email, fb_info in fb_users.items():
            processed_emails.add(fb_email)
            if fb_email in db_map:
                db_user = db_map[fb_email]
                if not db_user.firebase_uid:
                    db_user.firebase_uid = fb_info["uid"]
                    db_user.save(update_fields=("firebase_uid", "updated_at"))

                user_dict = {
                    "public_id": str(db_user.public_id),
                    "firebase_uid": fb_info["uid"],
                    "email": db_user.email,
                    "email_verified": db_user.email_verified or fb_info["email_verified"],
                    "is_active": db_user.is_active,
                    "full_name": db_user.full_name or "No record in DB",
                    "phone": db_user.phone or "No record in DB",
                    "role": db_user.role or "No record in DB",
                    "city": db_user.city or "No record in DB",
                    "district": db_user.district or "",
                    "province": db_user.province or "",
                    "country": db_user.country or "Pakistan",
                    "last_seen": db_user.last_seen.isoformat() if db_user.last_seen else None,
                    "date_joined": db_user.date_joined.isoformat() if hasattr(db_user, 'date_joined') and db_user.date_joined else (db_user.created_at.isoformat() if hasattr(db_user, 'created_at') and db_user.created_at else None),
                    "matched": True,
                    "match_status": "MATCHED",
                }
                matched_users.append(user_dict)
                all_firebase_records.append(user_dict)
            else:
                created_iso = None
                if fb_info.get("creation_timestamp"):
                    try:
                        from datetime import datetime, timezone as dt_tz
                        created_iso = datetime.fromtimestamp(fb_info["creation_timestamp"] / 1000, tz=dt_tz.utc).isoformat()
                    except Exception:
                        pass
                user_dict = {
                    "public_id": None,
                    "firebase_uid": fb_info["uid"],
                    "email": fb_info["email"],
                    "email_verified": fb_info["email_verified"],
                    "is_active": not fb_info["disabled"],
                    "full_name": fb_info["display_name"] or "No record in DB",
                    "phone": "No record in DB",
                    "role": "No record in DB",
                    "city": "No record in DB",
                    "district": "",
                    "province": "",
                    "country": "",
                    "last_seen": None,
                    "date_joined": created_iso,
                    "matched": False,
                    "match_status": "FIREBASE_ONLY",
                }
                unmatched_firebase_users.append(user_dict)
                all_firebase_records.append(user_dict)

        # Count PostgreSQL-only users EXCLUDED from directory (STRICT MATCHING RULE)
        excluded_db_only = [u for clean_email, u in db_map.items() if clean_email not in processed_emails]

        # Apply filtering
        role_filter = request.query_params.get("role")
        is_active_filter = request.query_params.get("is_active")
        match_status_filter = request.query_params.get("match_status")
        search_query = (request.query_params.get("search") or "").strip().lower()

        filtered_all = all_firebase_records
        filtered_matched = matched_users
        filtered_unmatched_fb = unmatched_firebase_users

        if role_filter:
            filtered_all = [r for r in filtered_all if r["role"] == role_filter]
            filtered_matched = [r for r in filtered_matched if r["role"] == role_filter]
            filtered_unmatched_fb = [r for r in filtered_unmatched_fb if r["role"] == role_filter]
        if is_active_filter is not None and is_active_filter != "":
            active_bool = is_active_filter.lower() in ("true", "1")
            filtered_all = [r for r in filtered_all if r["is_active"] == active_bool]
            filtered_matched = [r for r in filtered_matched if r["is_active"] == active_bool]
            filtered_unmatched_fb = [r for r in filtered_unmatched_fb if r["is_active"] == active_bool]
        if match_status_filter:
            filtered_all = [r for r in filtered_all if r["match_status"] == match_status_filter]
            if match_status_filter == "MATCHED":
                filtered_unmatched_fb = []
            elif match_status_filter == "FIREBASE_ONLY":
                filtered_matched = []
        if search_query:
            filtered_all = [
                r for r in filtered_all
                if search_query in r["email"].lower()
                or search_query in r["full_name"].lower()
                or search_query in r["city"].lower()
                or search_query in (r["phone"] or "").lower()
            ]
            filtered_matched = [
                r for r in filtered_matched
                if search_query in r["email"].lower()
                or search_query in r["full_name"].lower()
                or search_query in r["city"].lower()
                or search_query in (r["phone"] or "").lower()
            ]
            filtered_unmatched_fb = [
                r for r in filtered_unmatched_fb
                if search_query in r["email"].lower()
                or search_query in r["full_name"].lower()
            ]

        payload = {
            "results": filtered_all,
            "matched_users": filtered_matched,
            "unmatched_firebase_users": filtered_unmatched_fb,
            "summary": {
                "total_firebase_users": len(fb_users),
                "total_matched_users": len(matched_users),
                "total_unmatched_firebase": len(unmatched_firebase_users),
                "excluded_db_only_count": len(excluded_db_only),
            }
        }
        return response.Response(payload)






class UserDetail(AdminBase, generics.RetrieveAPIView):
    serializer_class = UserSerializer
    queryset = User.objects.all()
    lookup_field = "public_id"


class UserState(AdminBase, views.APIView):
    active = False

    @extend_schema(request=None, responses=UserSerializer)
    def post(self, request, public_id):
        target_user = get_object_or_404(User, public_id=public_id)
        if not self.active and target_user == request.user:
            return response.Response(
                {"detail": "Administrators cannot suspend their own account."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        requester_is_super_admin = request.user.role == User.Role.SUPER_ADMIN or request.user.is_superuser
        if target_user.role in (User.Role.ADMIN, User.Role.SUPER_ADMIN) and not requester_is_super_admin:
            return response.Response(
                {"detail": "Only a Super Admin can change an administrator's active state."},
                status=status.HTTP_403_FORBIDDEN,
            )
        if not self.active:
            if target_user.role == User.Role.SUPER_ADMIN or target_user.is_superuser:
                return response.Response({"detail": "The Super Admin account cannot be suspended."}, status=status.HTTP_400_BAD_REQUEST)

        if target_user.firebase_uid:
            try:
                from common.authentication import _firebase_app
                from firebase_admin import auth as fb_auth
                app = _firebase_app()
                fb_auth.update_user(target_user.firebase_uid, disabled=not self.active, app=app)
            except Exception as exc:
                logger.error("Firebase state update failed for %s: %s", target_user.email, exc)

        target_user.is_active = self.active
        target_user.save(update_fields=("is_active", "updated_at"))
        audit(request, "user.activated" if self.active else "user.suspended", target_user)
        return response.Response(UserSerializer(target_user).data)


class Activate(UserState):
    active = True


class CreateAdminView(SuperAdminBase, views.APIView):
    @extend_schema(request=AdminCreateSerializer, responses=UserSerializer)
    def post(self, request):
        serializer = AdminCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        email = serializer.validated_data["email"]
        password = serializer.validated_data["password"]
        full_name = serializer.validated_data["full_name"]
        phone = serializer.validated_data.get("phone") or None
        city = serializer.validated_data.get("city", "")

        existing_db = User.objects.filter(email__iexact=email).first()
        if existing_db and (existing_db.role in (User.Role.ADMIN, User.Role.SUPER_ADMIN)):
            return response.Response({"detail": "An administrator account with this email already exists."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            from common.authentication import _firebase_app
            from firebase_admin import auth as fb_auth
            app = _firebase_app()
        except Exception as exc:
            return response.Response({"detail": f"Firebase initialization failed: {str(exc)}"}, status=status.HTTP_502_BAD_GATEWAY)

        fb_user = None
        created_fb = False
        try:
            fb_user = fb_auth.get_user_by_email(email, app=app)
        except fb_auth.UserNotFoundError:
            try:
                fb_user = fb_auth.create_user(
                    email=email,
                    password=password,
                    display_name=full_name or email.split("@")[0].capitalize(),
                    email_verified=True,
                    app=app,
                )
                created_fb = True
            except Exception as exc:
                return response.Response({"detail": f"Failed to create Firebase account: {str(exc)}"}, status=status.HTTP_400_BAD_REQUEST)
        except Exception as exc:
            return response.Response({"detail": f"Failed to verify Firebase account: {str(exc)}"}, status=status.HTTP_400_BAD_REQUEST)

        from django.db import transaction
        try:
            with transaction.atomic():
                if existing_db:
                    user = existing_db
                    user.role = User.Role.ADMIN
                    user.firebase_uid = fb_user.uid
                    user.is_staff = True
                    user.is_active = True
                    if full_name: user.full_name = full_name
                    if phone: user.phone = phone
                    if city: user.city = city
                    user.save()
                    created = False
                else:
                    user = User.objects.create(
                        email=email,
                        full_name=full_name or email.split("@")[0].capitalize(),
                        role=User.Role.ADMIN,
                        firebase_uid=fb_user.uid,
                        is_staff=True,
                        is_active=True,
                        email_verified=True,
                        phone=phone,
                        city=city,
                    )
                    user.set_unusable_password()
                    created = True
        except Exception as exc:
            if created_fb and fb_user:
                try:
                    fb_auth.delete_user(fb_user.uid, app=app)
                except Exception:
                    pass
            return response.Response({"detail": f"Database user creation failed: {str(exc)}"}, status=status.HTTP_400_BAD_REQUEST)

        audit(request, "admin.created" if created else "admin.promoted", user)
        return response.Response(UserSerializer(user).data, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


class DemoteAdminView(SuperAdminBase, views.APIView):
    @extend_schema(request=OpenApiTypes.OBJECT, responses=UserSerializer)
    def post(self, request, public_id):
        target_user = get_object_or_404(User, public_id=public_id)
        if target_user == request.user:
            return response.Response({"detail": "You cannot demote your own admin account."}, status=status.HTTP_400_BAD_REQUEST)
        if target_user.role == User.Role.SUPER_ADMIN or target_user.is_superuser:
            return response.Response({"detail": "The Super Admin account cannot be demoted."}, status=status.HTTP_400_BAD_REQUEST)

        new_role = request.data.get("new_role") or User.Role.FARMER
        target_user.role = new_role
        target_user.is_staff = False
        target_user.is_superuser = False
        target_user.save(update_fields=("role", "is_staff", "is_superuser", "updated_at"))
        audit(request, "admin.demoted", target_user, {"new_role": new_role})
        return response.Response(UserSerializer(target_user).data)


class DeleteAdminView(SuperAdminBase, views.APIView):
    @extend_schema(request=None, responses=OpenApiTypes.OBJECT)
    def delete(self, request, public_id):
        return self._remove_admin(request, public_id)

    @extend_schema(request=None, responses=OpenApiTypes.OBJECT)
    def post(self, request, public_id):
        return self._remove_admin(request, public_id)

    def _remove_admin(self, request, public_id):
        target_user = get_object_or_404(User, public_id=public_id)
        if target_user == request.user:
            return response.Response({"detail": "Super Admins cannot remove their own account."}, status=status.HTTP_400_BAD_REQUEST)
        if target_user.role == User.Role.SUPER_ADMIN or target_user.is_superuser:
            return response.Response({"detail": "The Super Admin account cannot be removed."}, status=status.HTTP_400_BAD_REQUEST)

        if target_user.firebase_uid:
            try:
                from common.authentication import _firebase_app
                from firebase_admin import auth as fb_auth
                app = _firebase_app()
                try:
                    fb_auth.delete_user(target_user.firebase_uid, app=app)
                except Exception:
                    fb_auth.update_user(target_user.firebase_uid, disabled=True, app=app)
            except Exception as exc:
                logger.error("Failed to remove Firebase Auth user for %s: %s", target_user.email, exc)

        email = target_user.email
        target_user.is_active = False
        target_user.role = User.Role.FARMER
        target_user.is_staff = False
        target_user.is_superuser = False
        target_user.save(update_fields=("is_active", "role", "is_staff", "is_superuser", "updated_at"))

        audit(request, "admin.removed", target_user, {"email": email})
        return response.Response({"detail": f"Admin account '{email}' removed successfully.", "public_id": str(public_id)})


class PendingListings(AdminBase, generics.ListAPIView):
    serializer_class = ListingSerializer
    queryset = Listing.objects.filter(status="PENDING_APPROVAL").select_related("seller")


class ListingModerate(AdminBase, views.APIView):
    listing_status = "ACTIVE"

    @extend_schema(request=OpenApiTypes.OBJECT, responses=ListingSerializer)
    def post(self, request, public_id):
        reason_serializer = AdminReasonSerializer(data=request.data)
        reason_serializer.is_valid(raise_exception=True)
        item = get_object_or_404(Listing, public_id=public_id)
        if item.status != "PENDING_APPROVAL":
            return response.Response({"status": ["Only pending listings can be moderated."]}, status=400)
        item.status = self.listing_status
        reason_data = reason_serializer.validated_data
        item.rejection_reason = (reason_data.get("rejection_reason") or reason_data.get("reason", "")) if self.listing_status == "REJECTED" else ""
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
        reason_serializer = AdminReasonSerializer(data=request.data)
        reason_serializer.is_valid(raise_exception=True)
        item = get_object_or_404(Report, public_id=public_id)
        item.status = self.report_status
        item.resolution_notes = reason_serializer.validated_data.get("resolution_notes", "")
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


from apps.market_prices.models import MarketPrice
from apps.notifications.models import Notification


class ActivateCommunity(AdminBase, views.APIView):
    model = CommunityPost

    @extend_schema(request=None, responses=OpenApiTypes.OBJECT)
    def post(self, request, public_id):
        item = get_object_or_404(self.model, public_id=public_id)
        item.is_active = True
        item.save(update_fields=("is_active", "updated_at"))
        return response.Response({"public_id": item.public_id, "is_active": True})


class ActivateComment(ActivateCommunity):
    model = PostComment


class DelistListing(AdminBase, views.APIView):
    @extend_schema(request=None, responses=ListingSerializer)
    def post(self, request, public_id):
        reason_serializer = AdminReasonSerializer(data=request.data)
        reason_serializer.is_valid(raise_exception=True)
        listing = get_object_or_404(Listing, public_id=public_id)
        listing.status = Listing.Status.REJECTED
        reason_data = reason_serializer.validated_data
        listing.rejection_reason = reason_data.get("rejection_reason") or reason_data.get("reason") or "Delisted by Super Admin"
        listing.save(update_fields=("status", "rejection_reason", "updated_at"))
        audit(request, "listing.delisted", listing)
        return response.Response(ListingSerializer(listing).data)


class TogglePriceActive(AdminBase, views.APIView):
    @extend_schema(request=None, responses=OpenApiTypes.OBJECT)
    def post(self, request, public_id):
        price = get_object_or_404(MarketPrice, public_id=public_id)
        price.is_active = not price.is_active
        price.save(update_fields=("is_active", "updated_at"))
        return response.Response({"public_id": price.public_id, "is_active": price.is_active})


class BroadcastNotification(AdminBase, views.APIView):
    @extend_schema(request=BroadcastNotificationSerializer, responses=OpenApiTypes.OBJECT)
    def post(self, request):
        serializer = BroadcastNotificationSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        title = serializer.validated_data["title"]
        body = serializer.validated_data["body"]
        ntype = serializer.validated_data["type"]
        target_role = serializer.validated_data["target_role"]

        qs = User.objects.filter(is_active=True)
        if target_role != "ALL":
            qs = qs.filter(role=target_role)

        notifications = [
            Notification(
                user=u,
                type=ntype,
                title=title,
                body=body,
                metadata={"broadcast": True, "by_admin": request.user.email}
            )
            for u in qs
        ]
        created = Notification.objects.bulk_create(notifications)
        audit(request, "notification.broadcast", request.user, {"title": title, "count": len(created), "target_role": target_role})
        return response.Response({"detail": f"Broadcast notification sent to {len(created)} users.", "count": len(created)})


class AuditLogs(AdminBase, generics.ListAPIView):
    serializer_class = AuditLogSerializer
    queryset = AdminAuditLog.objects.select_related("actor").all().order_by("-created_at")
    filterset_fields = ("action", "target_type")
    search_fields = ("action", "target_type", "target_public_id", "actor__email", "actor__full_name")


