from django.db import IntegrityError, transaction
from django.utils import timezone
from drf_spectacular.utils import extend_schema
from rest_framework import generics, permissions, response, status, views
from rest_framework.exceptions import APIException, AuthenticationFailed

from common.authentication import extract_bearer_token, verify_firebase_token

from .models import User
from .serializers import OnboardSerializer, UserSerializer
from common.profile_validation import validate_gmail_email, phone_lookup_values


class AccountConflict(APIException):
    status_code = status.HTTP_409_CONFLICT
    default_code = "account_conflict"
    default_detail = "This Firebase identity cannot be linked to the existing account."


class OnboardView(views.APIView):
    permission_classes = [permissions.AllowAny]
    authentication_classes = []

    @extend_schema(request=OnboardSerializer, responses={200: UserSerializer, 201: UserSerializer})
    def post(self, request):
        token = extract_bearer_token(request)
        claims = verify_firebase_token(token)
        firebase_uid = claims["uid"]
        email = (claims.get("email") or "").strip().lower()
        if not email:
            raise AuthenticationFailed("The Firebase account does not contain an email address.", code="firebase_email_required")
        email = validate_gmail_email(email)

        serializer = OnboardSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        profile = serializer.validated_data
        if User.objects.filter(phone__in=phone_lookup_values(profile["phone"])).exclude(firebase_uid=firebase_uid).exists():
            return response.Response({"phone": ["This phone number is already in use."]}, status=status.HTTP_400_BAD_REQUEST)
        created = False
        try:
            with transaction.atomic():
                user = User.objects.select_for_update().filter(firebase_uid=firebase_uid).first()
                if user is None:
                    user = User.objects.select_for_update().filter(email__iexact=email).first()
                    if user and user.firebase_uid != firebase_uid:
                        if user.firebase_uid or not claims.get("email_verified"):
                            raise AccountConflict()
                        user.firebase_uid = firebase_uid
                    elif user is None:
                        user = User(firebase_uid=firebase_uid, email=email)
                        user.set_unusable_password()
                        created = True

                if not user.is_active:
                    raise AuthenticationFailed("This account is suspended.", code="account_suspended")

                # Existing roles are authoritative; role is accepted only at first creation.
                if created:
                    user.role = profile["role"]
                user.full_name = profile["full_name"]
                for field in ("phone", "city", "district", "province", "country"):
                    if field in profile:
                        setattr(user, field, profile[field])
                user.email_verified = bool(claims.get("email_verified"))
                user.last_seen = timezone.now()
                user.save()

                # Farm details are part of farmer onboarding. Create them here,
                # under the verified account, instead of making registration
                # depend on a separate farmer-only API request from the client.
                farm_size = profile.get("farm_size")
                farm_name = profile.get("farm_name", "").strip()
                if (
                    user.role == User.Role.FARMER
                    and farm_size is not None
                    and farm_name
                    and not user.farms.exists()
                ):
                    from apps.farms.models import Farm

                    Farm.objects.create(
                        owner=user,
                        name=farm_name,
                        area=farm_size,
                        area_unit=Farm.AreaUnit.ACRE,
                        city=user.city,
                        district=user.district,
                        province=user.province,
                    )
        except IntegrityError as exc:
            raise AccountConflict() from exc

        return response.Response(UserSerializer(user).data, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


class MeView(generics.RetrieveUpdateAPIView):
    serializer_class = UserSerializer

    def get_object(self):
        return self.request.user


class AdminLoginView(views.APIView):
    permission_classes = [permissions.AllowAny]
    authentication_classes = []

    def post(self, request):
        from django.contrib.auth import authenticate
        email = (request.data.get("email") or "").strip().lower()
        password = request.data.get("password") or ""
        if not email or not password:
            return response.Response({"detail": "Email and password are required."}, status=status.HTTP_400_BAD_REQUEST)
        user = authenticate(request, username=email, password=password)
        if user is None:
            return response.Response({"detail": "Invalid credentials."}, status=status.HTTP_401_UNAUTHORIZED)
        if not (user.is_staff or user.is_superuser or user.role in (User.Role.ADMIN, User.Role.SUPER_ADMIN)):
            return response.Response({"detail": "Access denied. Admin privileges required."}, status=status.HTTP_403_FORBIDDEN)
        return response.Response({
            "detail": "Login successful",
            "user": UserSerializer(user).data
        })


class AdminLogoutView(views.APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        from django.contrib.auth import logout
        logout(request)
        return response.Response({"detail": "Logged out successfully"})


class FirebaseAuthView(views.APIView):
    permission_classes = [permissions.AllowAny]
    authentication_classes = []

    def post(self, request):
        token = request.data.get("id_token")
        if not token:
            try:
                token = extract_bearer_token(request)
            except Exception:
                return response.Response({"detail": "Firebase ID token is required."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            claims = verify_firebase_token(token)
        except Exception as exc:
            return response.Response({"detail": f"Firebase authentication failed: {str(exc)}"}, status=status.HTTP_401_UNAUTHORIZED)

        firebase_uid = claims["uid"]
        email = (claims.get("email") or "").strip().lower()

        if not email:
            return response.Response({"detail": "The Firebase account does not contain an email address."}, status=status.HTTP_400_BAD_REQUEST)

        user = User.objects.filter(firebase_uid=firebase_uid).first()
        if user is None:
            user = User.objects.filter(email__iexact=email).first()
            if user:
                if user.firebase_uid and user.firebase_uid != firebase_uid:
                    return response.Response(
                        {"detail": "This Firebase identity cannot be linked to the existing account."},
                        status=status.HTTP_409_CONFLICT,
                    )
                if not claims.get("email_verified"):
                    return response.Response(
                        {"detail": "Email verification is required before linking this Firebase identity."},
                        status=status.HTTP_403_FORBIDDEN,
                    )
                user.firebase_uid = firebase_uid
                user.email_verified = True
                user.save(update_fields=("firebase_uid", "email_verified", "updated_at"))
            else:
                return response.Response(
                    {"detail": "No account found in database for this email. Admin privileges required."},
                    status=status.HTTP_403_FORBIDDEN
                )

        if not user.is_active:
            return response.Response({"detail": "This account is suspended."}, status=status.HTTP_403_FORBIDDEN)

        if not (user.is_staff or user.is_superuser or user.role in (User.Role.ADMIN, User.Role.SUPER_ADMIN)):
            return response.Response(
                {"detail": "Access denied. Admin privileges required in database."},
                status=status.HTTP_403_FORBIDDEN
            )

        user.last_seen = timezone.now()
        user.save(update_fields=("last_seen",))

        return response.Response({
            "detail": "Firebase authentication successful",
            "user": UserSerializer(user).data
        })


class ChangePasswordView(views.APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        new_password = request.data.get("new_password") or ""
        if not new_password or len(new_password) < 6:
            return response.Response({"detail": "New password must be at least 6 characters long."}, status=status.HTTP_400_BAD_REQUEST)

        user = request.user
        if not user.firebase_uid:
            return response.Response({"detail": "Firebase UID not found for this user account."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            from common.authentication import _firebase_app
            from firebase_admin import auth as fb_auth
            app = _firebase_app()
            fb_auth.update_user(user.firebase_uid, password=new_password, app=app)
            return response.Response({"detail": "Password updated successfully in Firebase Authentication."})
        except Exception as exc:
            return response.Response({"detail": f"Failed to update password in Firebase: {str(exc)}"}, status=status.HTTP_400_BAD_REQUEST)



