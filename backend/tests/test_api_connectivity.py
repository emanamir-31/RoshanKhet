import pytest
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.community.models import CommunityPost, PostComment


pytestmark = pytest.mark.django_db


def test_hosting_health_probes_are_not_blocked_by_user_rate_limits(monkeypatch):
    monkeypatch.setattr('rest_framework.throttling.AnonRateThrottle.allow_request', lambda *args: False)
    client = APIClient()
    assert client.get('/api/health/').status_code == 200
    assert client.get('/api/health/ready/').status_code == 200


def test_admin_comment_collection_matches_react_admin_contract():
    admin = User.objects.create_user(
        email="connectivity-admin@example.com",
        full_name="Connectivity Admin",
        role=User.Role.ADMIN,
    )
    farmer = User.objects.create_user(
        email="connectivity-farmer@example.com",
        full_name="Connectivity Farmer",
        role=User.Role.FARMER,
    )
    post = CommunityPost.objects.create(
        author=farmer,
        title="Crop question",
        content="How should this be treated?",
    )
    comment = PostComment.objects.create(
        post=post,
        author=farmer,
        content="Example response",
    )
    client = APIClient()
    client.force_authenticate(admin)

    response = client.get("/api/community/comments/")

    assert response.status_code == 200
    assert response.data["count"] == 1
    assert response.data["results"][0]["public_id"] == str(comment.public_id)
