import pytest
from unittest.mock import patch, MagicMock, ANY
from firebase_admin import auth
from django.core.management import call_command
from rest_framework.test import APIClient
from apps.accounts.models import User

pytestmark = pytest.mark.django_db


def create_test_user(email, role=User.Role.FARMER, full_name="Test User", firebase_uid=None, is_active=True):
    return User.objects.create(
        email=email,
        full_name=full_name,
        role=role,
        is_active=is_active,
        is_staff=(role in (User.Role.ADMIN, User.Role.SUPER_ADMIN)),
        is_superuser=(role == User.Role.SUPER_ADMIN),
        firebase_uid=firebase_uid or f"uid-{email.split('@')[0]}",
        email_verified=True,
    )


def test_setup_super_admin_command():
    mock_fb_user = MagicMock()
    mock_fb_user.uid = "superadmin-uid-123"

    with patch("apps.accounts.management.commands.setup_super_admin._firebase_app"), \
         patch("firebase_admin.auth.get_user_by_email", return_value=mock_fb_user):
        call_command("setup_super_admin", email="admin@roshankhet.com", password="AdminPassword123")

    user = User.objects.get(email="admin@roshankhet.com")
    assert user.role == User.Role.SUPER_ADMIN
    assert user.is_staff is True
    assert user.is_superuser is True
    assert user.firebase_uid == "superadmin-uid-123"


def test_firebase_auth_login_superadmin_and_admin():
    super_admin = create_test_user("superadmin@roshankhet.com", role=User.Role.SUPER_ADMIN, firebase_uid="fb-super-uid")
    admin = create_test_user("admin1@roshankhet.com", role=User.Role.ADMIN, firebase_uid="fb-admin-uid")

    client = APIClient()

    # Super Admin Login
    with patch("apps.accounts.views.verify_firebase_token", return_value={"uid": "fb-super-uid", "email": "superadmin@roshankhet.com", "email_verified": True}):
        res = client.post("/api/accounts/firebase-auth/", {"id_token": "valid-token"})
        assert res.status_code == 200
        assert res.data["user"]["role"] == "SUPER_ADMIN"

    # Normal Admin Login
    with patch("apps.accounts.views.verify_firebase_token", return_value={"uid": "fb-admin-uid", "email": "admin1@roshankhet.com", "email_verified": True}):
        res = client.post("/api/accounts/firebase-auth/", {"id_token": "valid-token"})
        assert res.status_code == 200
        assert res.data["user"]["role"] == "ADMIN"


def test_firebase_auth_login_denies_non_admins_and_suspended():
    farmer = create_test_user("farmer@example.com", role=User.Role.FARMER, firebase_uid="fb-farmer-uid")
    suspended_admin = create_test_user("suspended@roshankhet.com", role=User.Role.ADMIN, firebase_uid="fb-suspended-uid", is_active=False)

    client = APIClient()

    # Farmer denied
    with patch("apps.accounts.views.verify_firebase_token", return_value={"uid": "fb-farmer-uid", "email": "farmer@example.com"}):
        res = client.post("/api/accounts/firebase-auth/", {"id_token": "valid-token"})
        assert res.status_code == 403
        assert "Admin privileges required" in res.data["detail"]

    # Suspended admin denied
    with patch("apps.accounts.views.verify_firebase_token", return_value={"uid": "fb-suspended-uid", "email": "suspended@roshankhet.com"}):
        res = client.post("/api/accounts/firebase-auth/", {"id_token": "valid-token"})
        assert res.status_code == 403
        assert "suspended" in res.data["detail"]


def test_super_admin_can_create_admin_with_atomic_rollback():
    super_admin = create_test_user("superadmin@roshankhet.com", role=User.Role.SUPER_ADMIN)
    client = APIClient()
    client.force_authenticate(super_admin)

    mock_created_fb = MagicMock()
    mock_created_fb.uid = "new-admin-fb-uid"

    with patch("common.authentication._firebase_app"), \
         patch("firebase_admin.auth.get_user_by_email", side_effect=auth.UserNotFoundError("Not found")), \
         patch("firebase_admin.auth.create_user", return_value=mock_created_fb):
        res = client.post("/api/admin/users/create-admin/", {
            "email": "newadmin@roshankhet.com",
            "password": "SecurePassword123",
            "full_name": "New Admin User",
            "city": "Lahore"
        })
        assert res.status_code == 201
        assert res.data["email"] == "newadmin@roshankhet.com"
        assert res.data["role"] == "ADMIN"

    new_user = User.objects.get(email="newadmin@roshankhet.com")
    assert new_user.firebase_uid == "new-admin-fb-uid"
    assert new_user.role == User.Role.ADMIN


def test_normal_admin_cannot_create_suspend_or_delete_admins():
    admin = create_test_user("admin1@roshankhet.com", role=User.Role.ADMIN)
    target_admin = create_test_user("target@roshankhet.com", role=User.Role.ADMIN)
    client = APIClient()
    client.force_authenticate(admin)

    # Attempt create admin
    res_create = client.post("/api/admin/users/create-admin/", {"email": "test@roshankhet.com", "password": "pass123456"})
    assert res_create.status_code == 403

    # Attempt suspend admin
    res_suspend = client.post(f"/api/admin/users/{target_admin.public_id}/suspend/")
    assert res_suspend.status_code == 403

    # Attempt activate admin
    res_activate = client.post(f"/api/admin/users/{target_admin.public_id}/activate/")
    assert res_activate.status_code == 403

    # Attempt delete admin
    res_delete = client.post(f"/api/admin/users/{target_admin.public_id}/delete/")
    assert res_delete.status_code == 403


def test_super_admin_self_action_safeguards():
    super_admin = create_test_user("superadmin@roshankhet.com", role=User.Role.SUPER_ADMIN)
    client = APIClient()
    client.force_authenticate(super_admin)

    # Cannot suspend self
    res_suspend = client.post(f"/api/admin/users/{super_admin.public_id}/suspend/")
    assert res_suspend.status_code == 400
    assert "cannot suspend" in res_suspend.data["detail"].lower()

    # Cannot delete self
    res_delete = client.post(f"/api/admin/users/{super_admin.public_id}/delete/")
    assert res_delete.status_code == 400
    assert "cannot remove" in res_delete.data["detail"].lower()

    # Cannot demote self
    res_demote = client.post(f"/api/admin/users/{super_admin.public_id}/demote-admin/")
    assert res_demote.status_code == 400
    assert "cannot demote" in res_demote.data["detail"].lower()


def test_super_admin_can_suspend_activate_and_remove_admin():
    super_admin = create_test_user("superadmin@roshankhet.com", role=User.Role.SUPER_ADMIN)
    target_admin = create_test_user("targetadmin@roshankhet.com", role=User.Role.ADMIN, firebase_uid="fb-target-uid")

    client = APIClient()
    client.force_authenticate(super_admin)

    with patch("common.authentication._firebase_app"), \
         patch("firebase_admin.auth.update_user") as mock_fb_update, \
         patch("firebase_admin.auth.delete_user") as mock_fb_delete:

        # Suspend
        res_suspend = client.post(f"/api/admin/users/{target_admin.public_id}/suspend/")
        assert res_suspend.status_code == 200
        target_admin.refresh_from_db()
        assert target_admin.is_active is False
        mock_fb_update.assert_called_with("fb-target-uid", disabled=True, app=ANY)

        # Activate
        res_activate = client.post(f"/api/admin/users/{target_admin.public_id}/activate/")
        assert res_activate.status_code == 200
        target_admin.refresh_from_db()
        assert target_admin.is_active is True
        mock_fb_update.assert_called_with("fb-target-uid", disabled=False, app=ANY)

        # Remove
        res_delete = client.post(f"/api/admin/users/{target_admin.public_id}/delete/")
        assert res_delete.status_code == 200
        target_admin.refresh_from_db()
        assert target_admin.is_active is False
        assert target_admin.role == User.Role.FARMER
        mock_fb_delete.assert_called_with("fb-target-uid", app=ANY)


def test_change_password_endpoint():
    admin = create_test_user("admin@roshankhet.com", role=User.Role.ADMIN, firebase_uid="fb-admin-pwd-uid")
    client = APIClient()
    client.force_authenticate(admin)

    with patch("common.authentication._firebase_app"), \
         patch("firebase_admin.auth.update_user") as mock_fb_update:
        res = client.post("/api/accounts/change-password/", {"new_password": "NewSecretPassword123"})
        assert res.status_code == 200
        assert "updated successfully" in res.data["detail"].lower()
        mock_fb_update.assert_called_with("fb-admin-pwd-uid", password="NewSecretPassword123", app=ANY)

