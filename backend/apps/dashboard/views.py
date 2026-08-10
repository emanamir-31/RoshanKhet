from django.db.models import Avg, Count, Max, Sum
from rest_framework import response, views
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema

from common.permissions import IsAdmin
from apps.accounts.models import User
from apps.community.models import CommunityPost, PostComment, PostLike
from apps.crops.models import Crop
from apps.disease_detection.models import DiseaseScan
from apps.farms.models import Farm
from apps.feedback.models import Report
from apps.market_prices.models import MarketPrice
from apps.marketplace.models import Listing
from apps.orders.models import Order
from apps.payments.models import PaymentTransaction


def distribution(model, field, queryset=None):
    queryset = queryset if queryset is not None else model.objects.all()
    return list(queryset.values(field).annotate(count=Count("id")).order_by("-count", field))


class AdminView(views.APIView):
    permission_classes = [IsAdmin]


class Overview(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        diagnoses = DiseaseScan.objects.all()
        valid = diagnoses.filter(is_valid_image=True)
        payments = PaymentTransaction.objects.all()
        successful = payments.filter(status=PaymentTransaction.Status.SUCCESS)
        return response.Response({
            "total_users": User.objects.count(),
            "total_farmers": User.objects.filter(role="FARMER").count(),
            "total_buyers": User.objects.filter(role="BUYER").count(),
            "total_experts": User.objects.filter(role="EXPERT").count(),
            "active_users": User.objects.filter(is_active=True).count(),
            "suspended_users": User.objects.filter(is_active=False).count(),
            "total_farms": Farm.objects.count(),
            "active_crops": Crop.objects.filter(status=Crop.Status.ACTIVE).count(),
            "total_diagnoses": diagnoses.count(),
            "accepted_diagnoses": valid.count(),
            "rejected_diagnoses": diagnoses.filter(is_valid_image=False).count(),
            "disease_distribution": distribution(DiseaseScan, "predicted_disease", valid),
            "total_listings": Listing.objects.count(),
            "pending_listings": Listing.objects.filter(status=Listing.Status.PENDING).count(),
            "active_listings": Listing.objects.filter(status=Listing.Status.ACTIVE).count(),
            "sold_listings": Listing.objects.filter(status=Listing.Status.SOLD).count(),
            "total_orders": Order.objects.count(),
            "delivered_orders": Order.objects.filter(status=Order.Status.DELIVERED).count(),
            "cancelled_orders": Order.objects.filter(status=Order.Status.CANCELLED).count(),
            "successful_payments": successful.count(),
            "failed_payments": payments.filter(status=PaymentTransaction.Status.FAILED).count(),
            "mock_transaction_value": successful.aggregate(value=Sum("amount"))["value"] or 0,
            "payment_provider_context": "deterministic mock provider",
            "open_reports": Report.objects.filter(status=Report.Status.OPEN).count(),
            "resolved_reports": Report.objects.filter(status=Report.Status.RESOLVED).count(),
            "community_posts": CommunityPost.objects.filter(is_active=True).count(),
            "latest_mandi_update": MarketPrice.objects.aggregate(value=Max("fetched_at"))["value"],
        })


class Users(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        return response.Response({"total": User.objects.count(), "by_role": distribution(User, "role"), "by_active_state": distribution(User, "is_active")})


class Listings(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        return response.Response({"total": Listing.objects.count(), "by_status": distribution(Listing, "status"), "by_category": distribution(Listing, "category")})


class Orders(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        return response.Response({"total": Order.objects.count(), "by_status": distribution(Order, "status"), "by_payment_status": distribution(Order, "payment_status")})


class Payments(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        successful = PaymentTransaction.objects.filter(status=PaymentTransaction.Status.SUCCESS)
        return response.Response({"total": PaymentTransaction.objects.count(), "by_status": distribution(PaymentTransaction, "status"), "mock_transaction_value": successful.aggregate(value=Sum("amount"))["value"] or 0, "provider_context": "deterministic mock provider"})


class Diseases(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        scans = DiseaseScan.objects.all()
        valid = scans.filter(is_valid_image=True)
        return response.Response({
            "total_diagnoses": scans.count(),
            "accepted": valid.count(),
            "rejected": scans.filter(is_valid_image=False).count(),
            "disease_distribution": distribution(DiseaseScan, "predicted_disease", valid),
            "city_distribution": list(valid.values("crop__farm__city").annotate(count=Count("id")).order_by("-count")),
            "district_distribution": list(valid.values("crop__farm__district").annotate(count=Count("id")).order_by("-count")),
            "recent_trend": list(scans.values("created_at__date").annotate(count=Count("id")).order_by("-created_at__date")[:30]),
        })


class MandiRates(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        latest_date = MarketPrice.objects.aggregate(value=Max("price_date"))["value"]
        latest = MarketPrice.objects.filter(price_date=latest_date) if latest_date else MarketPrice.objects.none()
        return response.Response({
            "latest_ingestion_timestamp": MarketPrice.objects.aggregate(value=Max("fetched_at"))["value"],
            "markets": MarketPrice.objects.exclude(market=None).values("market_id").distinct().count(),
            "commodities": MarketPrice.objects.values("commodity_id").distinct().count(),
            "latest_price_count": latest.count(),
            "recent_history": list(MarketPrice.objects.values("price_date").annotate(records=Count("id"), average_price=Avg("average_price")).order_by("-price_date")[:30]),
            "sources": distribution(MarketPrice, "source"),
            "provider_context": "deterministic mock mandi provider",
        })


class Community(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        return response.Response({"posts": CommunityPost.objects.count(), "active_posts": CommunityPost.objects.filter(is_active=True).count(), "comments": PostComment.objects.count(), "active_comments": PostComment.objects.filter(is_active=True).count(), "likes": PostLike.objects.count(), "by_topic": distribution(CommunityPost, "topic")})


class Reports(AdminView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self, request):
        return response.Response({"total": Report.objects.count(), "by_status": distribution(Report, "status"), "by_target_type": distribution(Report, "target_type")})
