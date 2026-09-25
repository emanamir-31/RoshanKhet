import os
import logging
from django.core.management.base import BaseCommand
from django.conf import settings
from apps.accounts.models import User
from common.authentication import _firebase_app
from firebase_admin import auth

logger = logging.getLogger(__name__)

class Command(BaseCommand):
    help = "Creates or synchronizes the initial Super Admin account in both Firebase Authentication and PostgreSQL database."

    def add_arguments(self, parser):
        parser.add_argument(
            "--email",
            type=str,
            default=os.getenv("SUPER_ADMIN_EMAIL", "admin@roshankhet.com"),
            help="Super Admin email address",
        )
        parser.add_argument(
            "--password",
            type=str,
            default=os.getenv("SUPER_ADMIN_PASSWORD", "Admin@123456"),
            help="Super Admin initial password for Firebase Authentication",
        )
        parser.add_argument(
            "--name",
            type=str,
            default=os.getenv("SUPER_ADMIN_NAME", "Initial Super Admin"),
            help="Super Admin full name",
        )

    def handle(self, *args, **options):
        email = options["email"].strip().lower()
        password = options["password"]
        name = options["name"].strip()

        self.stdout.write(self.style.NOTICE(f"Setting up Super Admin for email: {email}"))

        # 1. Initialize Firebase Admin SDK
        try:
            app = _firebase_app()
        except Exception as exc:
            self.stderr.write(self.style.ERROR(f"Firebase Admin initialization failed: {str(exc)}"))
            return

        # 2. Synchronize with Firebase Authentication
        fb_user = None
        try:
            fb_user = auth.get_user_by_email(email, app=app)
            self.stdout.write(self.style.SUCCESS(f"Found existing Firebase user (UID: {fb_user.uid})."))
        except auth.UserNotFoundError:
            self.stdout.write(self.style.NOTICE(f"Firebase user not found. Creating new Firebase user..."))
            try:
                fb_user = auth.create_user(
                    email=email,
                    password=password,
                    display_name=name,
                    email_verified=True,
                    app=app,
                )
                self.stdout.write(self.style.SUCCESS(f"Successfully created Firebase user (UID: {fb_user.uid})."))
            except Exception as exc:
                self.stderr.write(self.style.ERROR(f"Failed to create Firebase user: {str(exc)}"))
                return
        except Exception as exc:
            self.stderr.write(self.style.ERROR(f"Failed to fetch Firebase user: {str(exc)}"))
            return

        fb_uid = fb_user.uid

        # 3. Synchronize with PostgreSQL User table
        user = User.objects.filter(email__iexact=email).first()
        if user is None:
            user = User(
                email=email,
                full_name=name,
                role=User.Role.SUPER_ADMIN,
                is_staff=True,
                is_superuser=True,
                is_active=True,
                email_verified=True,
                firebase_uid=fb_uid,
            )
            user.set_unusable_password()  # Passwords managed by Firebase Auth
            user.save()
            self.stdout.write(self.style.SUCCESS(f"Created new PostgreSQL Super Admin user (public_id: {user.public_id})."))
        else:
            updated = False
            if user.role != User.Role.SUPER_ADMIN:
                user.role = User.Role.SUPER_ADMIN
                updated = True
            if not user.is_staff or not user.is_superuser:
                user.is_staff = True
                user.is_superuser = True
                updated = True
            if not user.is_active:
                user.is_active = True
                updated = True
            if user.firebase_uid != fb_uid:
                user.firebase_uid = fb_uid
                updated = True
            if not user.full_name:
                user.full_name = name
                updated = True

            if updated:
                user.save()
                self.stdout.write(self.style.SUCCESS(f"Updated existing PostgreSQL user to SUPER_ADMIN (UID: {fb_uid})."))
            else:
                self.stdout.write(self.style.SUCCESS(f"PostgreSQL Super Admin user is already up-to-date (UID: {fb_uid})."))

        self.stdout.write(self.style.SUCCESS(f"Initial Super Admin setup completed successfully for {email}!"))
