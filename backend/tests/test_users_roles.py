import pytest
from unittest.mock import patch
from rest_framework.test import APIClient
from apps.accounts.models import User

pytestmark = pytest.mark.django_db


def create_user(email="user@example.com", role=User.Role.FARMER, full_name="Test User", city="Lahore"):
    return User.objects.create_user(
        email=email,
        password="password123",
        full_name=full_name,
        role=role,
        city=city,
        is_active=True,
    )


def test_admin_can_fetch_users_with_strict_firebase_matching():
    admin = create_user(email="admin@roshankhet.com", role=User.Role.ADMIN, full_name="Admin User")
    farmer = create_user(email="farmer@example.com", role=User.Role.FARMER, full_name="Farmer User", city="Faisalabad")
    db_only_user = create_user(email="olduser@gmail.com", role=User.Role.FARMER, full_name="Old DB User")

    mock_fb_users = {
        "farmer@example.com": {
            "uid": "fb-uid-farmer",
            "email": "farmer@example.com",
            "email_verified": True,
            "disabled": False,
            "display_name": "Farmer User",
            "creation_timestamp": 1600000000000,
        },
        "unmatched@example.com": {
            "uid": "fb-uid-unmatched",
            "email": "unmatched@example.com",
            "email_verified": False,
            "disabled": False,
            "display_name": "Unmatched Firebase User",
            "creation_timestamp": 1600000000000,
        }
    }

    client = APIClient()
    client.force_authenticate(admin)

    with patch("apps.admin_api.views.fetch_firebase_auth_users", return_value=(mock_fb_users, None)):
        res = client.get("/api/admin/users/")
        assert res.status_code == 200
        payload = res.data

        matched = payload["matched_users"]
        unmatched_fb = payload["unmatched_firebase_users"]
        summary = payload["summary"]

        # 1. Verify matched users (Farmer User)
        assert len(matched) == 1
        assert matched[0]["email"].lower() == "farmer@example.com"
        assert matched[0]["matched"] is True
        assert matched[0]["match_status"] == "MATCHED"
        assert matched[0]["role"] == "FARMER"
        assert matched[0]["city"] == "Faisalabad"

        # 2. Verify STRICT MATCHING RULE: olduser@gmail.com (DB Only) MUST BE EXCLUDED!
        assert not any(u["email"].lower() == "olduser@gmail.com" for u in matched)
        assert summary["excluded_db_only_count"] >= 1

        # 3. Verify unmatched Firebase user (unmatched@example.com)
        assert len(unmatched_fb) == 1
        assert unmatched_fb[0]["email"].lower() == "unmatched@example.com"
        assert unmatched_fb[0]["matched"] is False
        assert unmatched_fb[0]["match_status"] == "FIREBASE_ONLY"


def test_firebase_failure_returns_502_error():
    admin = create_user(email="admin@roshankhet.com", role=User.Role.ADMIN)
    client = APIClient()
    client.force_authenticate(admin)

    with patch("apps.admin_api.views.fetch_firebase_auth_users", return_value=(None, "Firebase connection timeout")):
        res = client.get("/api/admin/users/")
        assert res.status_code == 502
        assert res.data["code"] == "firebase_fetch_failed"


def test_non_admin_cannot_access_users_directory():
    farmer = create_user(email="farmer@example.com", role=User.Role.FARMER)
    client = APIClient()
    client.force_authenticate(farmer)
    res = client.get("/api/admin/users/")
    assert res.status_code == 403


def test_user_filtering_and_search():
    admin = create_user(email="admin@roshankhet.com", role=User.Role.ADMIN, full_name="Admin User")
    buyer = create_user(email="buyer@example.com", role=User.Role.BUYER, full_name="Buyer One", city="Multan")

    mock_fb_users = {
        "admin@roshankhet.com": {
            "uid": "fb-admin", "email": "admin@roshankhet.com", "email_verified": True, "disabled": False, "display_name": "Admin User", "creation_timestamp": 1600000000000
        },
        "buyer@example.com": {
            "uid": "fb-buyer", "email": "buyer@example.com", "email_verified": True, "disabled": False, "display_name": "Buyer One", "creation_timestamp": 1600000000000
        },
    }

    client = APIClient()
    client.force_authenticate(admin)

    with patch("apps.admin_api.views.fetch_firebase_auth_users", return_value=(mock_fb_users, None)):
        res = client.get("/api/admin/users/?role=BUYER")
        assert res.status_code == 200
        assert len(res.data["matched_users"]) == 1
        assert res.data["matched_users"][0]["email"] == "buyer@example.com"

        res_search = client.get("/api/admin/users/?search=multan")
        assert res_search.status_code == 200
        assert len(res_search.data["matched_users"]) == 1
        assert res_search.data["matched_users"][0]["city"] == "Multan"
