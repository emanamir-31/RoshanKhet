from django.db.models import Avg, Count
from rest_framework import serializers

from apps.accounts.models import User
from apps.community.models import CommunityPost
from apps.marketplace.models import Listing
from apps.orders.models import Order
from .models import Feedback, MarketplaceRating, Report


class RatingSerializer(serializers.ModelSerializer):
    order = serializers.SlugRelatedField(slug_field="public_id", queryset=Order.objects.all())
    reviewer = serializers.SlugRelatedField(slug_field="public_id", read_only=True)
    reviewed_user = serializers.SlugRelatedField(slug_field="public_id", read_only=True)

    class Meta:
        model = MarketplaceRating
        fields = ("public_id", "order", "reviewer", "reviewed_user", "score", "comment", "created_at", "updated_at")
        read_only_fields = ("public_id", "reviewer", "reviewed_user", "created_at", "updated_at")

    def validate_score(self, value):
        if not 1 <= value <= 5:
            raise serializers.ValidationError("Score must be between 1 and 5.")
        return value

    def validate(self, attrs):
        order = attrs["order"]
        reviewer = self.context["request"].user
        if order.status != Order.Status.DELIVERED:
            raise serializers.ValidationError({"order": "Only delivered orders may be rated."})
        if reviewer.id != order.buyer_id:
            raise serializers.ValidationError({"order": "Only the buyer may rate the seller for this order."})
        if MarketplaceRating.objects.filter(order=order, reviewer=reviewer).exists():
            raise serializers.ValidationError({"order": "You have already rated this order."})
        return attrs

    def create(self, validated_data):
        order = validated_data["order"]
        return MarketplaceRating.objects.create(
            reviewer=self.context["request"].user,
            reviewed_user=order.seller,
            **validated_data,
        )


class FeedbackSerializer(serializers.ModelSerializer):
    subject = serializers.CharField(max_length=180)
    message = serializers.CharField(max_length=5000)
    resolved_by = serializers.SlugRelatedField(slug_field="public_id", read_only=True)

    class Meta:
        model = Feedback
        fields = ("public_id", "category", "subject", "message", "status", "resolved_by", "created_at", "updated_at", "resolved_at")
        read_only_fields = ("public_id", "status", "resolved_by", "created_at", "updated_at", "resolved_at")


class ReportSerializer(serializers.ModelSerializer):
    reporter = serializers.SlugRelatedField(slug_field="public_id", read_only=True)
    reviewed_by = serializers.SlugRelatedField(slug_field="public_id", read_only=True)
    listing = serializers.SlugRelatedField(slug_field="public_id", queryset=Listing.objects.all(), required=False, allow_null=True)
    reported_user = serializers.SlugRelatedField(slug_field="public_id", queryset=User.objects.all(), required=False, allow_null=True)
    community_post = serializers.SlugRelatedField(slug_field="public_id", queryset=CommunityPost.objects.all(), required=False, allow_null=True)

    class Meta:
        model = Report
        fields = ("public_id", "reporter", "target_type", "listing", "reported_user", "community_post", "reason", "details", "status", "reviewed_by", "resolution_notes", "created_at", "updated_at", "resolved_at")
        read_only_fields = ("public_id", "reporter", "status", "reviewed_by", "resolution_notes", "created_at", "updated_at", "resolved_at")

    def validate(self, attrs):
        target_type = attrs.get("target_type")
        targets = {
            Report.Target.LISTING: attrs.get("listing"),
            Report.Target.USER: attrs.get("reported_user"),
            Report.Target.COMMUNITY_POST: attrs.get("community_post"),
        }
        supplied = [key for key, value in targets.items() if value is not None]
        if supplied != [target_type]:
            raise serializers.ValidationError("Provide exactly one target matching target_type.")
        request = self.context.get("request")
        if target_type == Report.Target.USER and request and targets[target_type] == request.user:
            raise serializers.ValidationError({"reported_user": "You cannot report yourself."})
        return attrs


class RatingSummarySerializer(serializers.Serializer):
    user = serializers.UUIDField()
    rating_count = serializers.IntegerField()
    average_score = serializers.DecimalField(max_digits=3, decimal_places=2, allow_null=True)

    @staticmethod
    def for_user(user):
        aggregate = user.ratings_received.aggregate(rating_count=Count("id"), average_score=Avg("score"))
        return {"user": user.public_id, **aggregate}
