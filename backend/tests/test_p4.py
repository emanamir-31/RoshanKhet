from decimal import Decimal

import pytest
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.community.models import CommunityPost, PostComment, PostLike
from apps.feedback.models import Feedback, MarketplaceRating, Report
from apps.marketplace.models import Listing
from apps.orders.models import Order
from apps.payments.models import PaymentTransaction

pytestmark = pytest.mark.django_db
PASSWORD = "Strong-pass-123"


def make_user(email, role="FARMER"):
    return User.objects.create_user(email=email, password=PASSWORD, full_name=email, role=role)


def client(user):
    result = APIClient()
    result.force_authenticate(user)
    return result


def make_listing(seller, status=Listing.Status.ACTIVE):
    return Listing.objects.create(seller=seller, title="Wheat", category="CROP", crop_type="Wheat", price=100, quantity=20, quantity_unit="kg", city="Lahore", district="Lahore", province="Punjab", status=status)


def make_order(buyer, seller, status=Order.Status.DELIVERED):
    listing = make_listing(seller)
    return Order.objects.create(buyer=buyer, seller=seller, listing=listing, quantity=2, unit_price=100, total_amount=200, status=status)


def test_community_roles_ownership_comments_likes_and_filters():
    farmer = make_user("farmer-p4@example.com")
    buyer = make_user("buyer-p4@example.com", "BUYER")
    expert = make_user("expert-p4@example.com", "EXPERT")
    for actor in (farmer, buyer, expert):
        result = client(actor).post("/api/community/posts/", {"title": "Crop help", "content": "Advice", "topic": "HEALTH", "crop_type": "Wheat", "author": str(buyer.public_id)})
        assert result.status_code == 201
        assert CommunityPost.objects.get(public_id=result.data["public_id"]).author == actor
    post = CommunityPost.objects.filter(author=farmer).first()
    assert client(buyer).patch(f"/api/community/posts/{post.public_id}/", {"content": "Hijacked"}).status_code == 404
    comment = client(buyer).post(f"/api/community/posts/{post.public_id}/comments/", {"content": "Useful"})
    assert comment.status_code == 201
    assert client(buyer).post(
        f"/api/community/posts/{post.public_id}/comments/", {"content": "x" * 5001}
    ).status_code == 400
    assert client(buyer).post(
        f"/api/community/posts/{post.public_id}/comments/", {"content": "   "}
    ).status_code == 400
    assert client(farmer).patch(f"/api/community/comments/{comment.data['public_id']}/", {"content": "Changed"}).status_code == 404
    like_url = f"/api/community/posts/{post.public_id}/like/"
    assert client(expert).post(like_url).status_code == 201
    assert client(expert).post(like_url).status_code == 200
    assert PostLike.objects.filter(post=post, user=expert).count() == 1
    assert client(expert).delete(like_url).status_code == 204
    filtered = client(farmer).get("/api/community/posts/?topic=HEALTH&crop_type=Wheat&search=Crop")
    assert filtered.status_code == 200 and filtered.data["count"] == 3


def test_community_and_feedback_required_text_and_maximum_lengths():
    farmer = make_user("validation-p4@example.com")
    api = client(farmer)
    assert api.post("/api/community/posts/", {"title": "   ", "content": "Valid"}).status_code == 400
    assert api.post("/api/community/posts/", {"title": "x" * 181, "content": "Valid"}).status_code == 400
    assert api.post("/api/community/posts/", {"title": "علی", "content": "x" * 5001}).status_code == 400
    good_post = api.post("/api/community/posts/", {"title": "  مدد  ", "content": "  متن  "})
    assert good_post.status_code == 201
    assert good_post.data["title"] == "مدد" and good_post.data["content"] == "متن"

    payload = {"category": "SUGGESTION", "subject": "Valid", "message": "Useful"}
    assert api.post("/api/feedback/", {**payload, "subject": "   "}).status_code == 400
    assert api.post("/api/feedback/", {**payload, "subject": "x" * 181}).status_code == 400
    assert api.post("/api/feedback/", {**payload, "message": "x" * 5001}).status_code == 400


def test_admin_community_moderation_soft_deactivates():
    farmer = make_user("post-owner-p4@example.com")
    admin = make_user("admin-p4@example.com", "ADMIN")
    post = CommunityPost.objects.create(author=farmer, content="Moderate me")
    comment = PostComment.objects.create(post=post, author=farmer, content="Moderate comment")
    assert client(admin).post(f"/api/admin/community/posts/{post.public_id}/deactivate/").status_code == 200
    assert client(admin).post(f"/api/admin/community/comments/{comment.public_id}/deactivate/").status_code == 200
    post.refresh_from_db(); comment.refresh_from_db()
    assert not post.is_active and not comment.is_active


def test_rating_requires_delivered_buyer_transaction_and_derives_seller():
    seller = make_user("seller-p4@example.com")
    buyer = make_user("rating-buyer-p4@example.com", "BUYER")
    outsider = make_user("outsider-p4@example.com", "BUYER")
    delivered = make_order(buyer, seller)
    url = "/api/feedback/ratings/"
    payload = {"order": str(delivered.public_id), "score": 5, "comment": "Good", "reviewed_user": str(outsider.public_id)}
    created = client(buyer).post(url, payload)
    assert created.status_code == 201
    rating = MarketplaceRating.objects.get(public_id=created.data["public_id"])
    assert rating.reviewed_user == seller and rating.reviewer == buyer
    assert client(buyer).post(url, payload).status_code == 400
    assert client(outsider).post(url, {"order": str(delivered.public_id), "score": 4}).status_code == 400
    pending = make_order(buyer, seller, Order.Status.CONFIRMED)
    assert client(buyer).post(url, {"order": str(pending.public_id), "score": 4}).status_code == 400
    invalid = make_order(buyer, seller)
    assert client(buyer).post(url, {"order": str(invalid.public_id), "score": 6}).status_code == 400


def test_feedback_scope_reports_and_admin_resolution():
    farmer = make_user("feedback-p4@example.com")
    other = make_user("other-feedback-p4@example.com", "BUYER")
    admin = make_user("admin-feedback-p4@example.com", "ADMIN")
    submitted = client(farmer).post("/api/feedback/", {"category": "SUGGESTION", "subject": "Improve", "message": "Please improve"})
    assert submitted.status_code == 201
    feedback_id = submitted.data["public_id"]
    assert client(farmer).get("/api/feedback/my-feedback/").data["count"] == 1
    assert client(other).get(f"/api/feedback/{feedback_id}/").status_code == 404
    assert client(admin).post(f"/api/admin/feedback/{feedback_id}/resolve/", {}).status_code == 200
    assert Feedback.objects.get(public_id=feedback_id).status == Feedback.Status.RESOLVED
    listing = make_listing(farmer)
    post = CommunityPost.objects.create(author=other, content="Reported")
    reports = [
        {"target_type": "LISTING", "listing": str(listing.public_id), "reason": "Suspicious"},
        {"target_type": "USER", "reported_user": str(other.public_id), "reason": "Behavior"},
        {"target_type": "COMMUNITY_POST", "community_post": str(post.public_id), "reason": "Content"},
    ]
    for payload in reports:
        assert client(farmer).post("/api/feedback/reports/", payload).status_code == 201
    invalid = {"target_type": "USER", "reported_user": str(other.public_id), "listing": str(listing.public_id), "reason": "Invalid"}
    assert client(farmer).post("/api/feedback/reports/", invalid).status_code == 400
    report = Report.objects.first()
    assert client(admin).post(
        f"/api/admin/reports/{report.public_id}/resolve/", {"resolution_notes": "x" * 2001}
    ).status_code == 400
    assert client(farmer).post(f"/api/admin/reports/{report.public_id}/resolve/", {}).status_code == 403
    assert client(admin).post(f"/api/admin/reports/{report.public_id}/review/", {}).data["status"] == "UNDER_REVIEW"
    assert client(admin).post(f"/api/admin/reports/{report.public_id}/resolve/", {"resolution_notes": "Reviewed"}).data["status"] == "RESOLVED"


def test_admin_user_management_and_dashboard_permissions_and_aggregates():
    admin = make_user("analytics-admin-p4@example.com", "ADMIN")
    farmer = make_user("managed-farmer-p4@example.com")
    buyer = make_user("analytics-buyer-p4@example.com", "BUYER")
    expert = make_user("analytics-expert-p4@example.com", "EXPERT")
    order = make_order(buyer, farmer)
    PaymentTransaction.objects.create(order=order, payer=buyer, amount=Decimal("200"), provider="MOCK", provider_reference="p4-success", status="SUCCESS")
    assert client(farmer).get("/api/admin/users/").status_code == 403
    assert client(admin).post(f"/api/admin/users/{admin.public_id}/suspend/").status_code == 400
    assert client(admin).post(f"/api/admin/users/{farmer.public_id}/suspend/").status_code == 200
    farmer.refresh_from_db(); assert not farmer.is_active and Order.objects.filter(pk=order.pk).exists()
    assert client(admin).post(f"/api/admin/users/{farmer.public_id}/activate/").status_code == 200
    assert client(buyer).get("/api/dashboard/overview/").status_code == 403
    overview = client(admin).get("/api/dashboard/overview/")
    assert overview.status_code == 200
    assert overview.data["total_experts"] == 1 and overview.data["delivered_orders"] == 1
    assert Decimal(overview.data["mock_transaction_value"]) == 200
    for endpoint in ("users", "listings", "orders", "payments", "diseases", "mandi-rates", "community", "reports"):
        assert client(admin).get(f"/api/dashboard/{endpoint}/").status_code == 200
