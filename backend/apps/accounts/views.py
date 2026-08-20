from django.db import IntegrityError, transaction
from django.utils import timezone
from drf_spectacular.utils import extend_schema
from rest_framework import generics, permissions, response, status, views
from rest_framework.exceptions import APIException, AuthenticationFailed

from common.authentication import extract_bearer_token, verify_firebase_token

from .models import User
from .serializers import OnboardSerializer, UserSerializer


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

        serializer = OnboardSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        profile = serializer.validated_data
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
        except IntegrityError as exc:
            raise AccountConflict() from exc

        return response.Response(UserSerializer(user).data, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


class MeView(generics.RetrieveUpdateAPIView):
    serializer_class = UserSerializer

    def get_object(self):
        return self.request.user
