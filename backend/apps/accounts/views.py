from rest_framework import generics, permissions, response, views
from .serializers import RegisterSerializer, LoginSerializer, UserSerializer,LogoutSerializer,PasswordResetRequestSerializer,PasswordResetConfirmSerializer
from drf_spectacular.utils import extend_schema
from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth.tokens import default_token_generator
from django.utils.http import urlsafe_base64_decode
from django.contrib.auth import get_user_model
class RegisterView(generics.CreateAPIView): serializer_class=RegisterSerializer; permission_classes=[permissions.AllowAny]
class LoginView(views.APIView):
    permission_classes=[permissions.AllowAny]
    @extend_schema(request=LoginSerializer,responses=LoginSerializer)
    def post(self,request): s=LoginSerializer(data=request.data,context={"request":request}); s.is_valid(raise_exception=True); return response.Response(s.validated_data)
class MeView(generics.RetrieveUpdateAPIView):
    serializer_class=UserSerializer
    def get_object(self): return self.request.user
class LogoutView(views.APIView):
    @extend_schema(request=LogoutSerializer,responses=None)
    def post(self,request):
        s=LogoutSerializer(data=request.data); s.is_valid(raise_exception=True)
        try: RefreshToken(s.validated_data["refresh"]).blacklist()
        except Exception: return response.Response({"detail":"Invalid refresh token."},status=400)
        return response.Response(status=204)
class PasswordResetRequestView(views.APIView):
    permission_classes=[permissions.AllowAny]
    @extend_schema(request=PasswordResetRequestSerializer,responses=dict)
    def post(self,request):
        s=PasswordResetRequestSerializer(data=request.data); s.is_valid(raise_exception=True)
        # Enumeration-safe. A delivery provider can send a signed token later.
        return response.Response({"detail":"If the account exists, reset instructions will be sent."})
class PasswordResetConfirmView(views.APIView):
    permission_classes=[permissions.AllowAny]
    @extend_schema(request=PasswordResetConfirmSerializer,responses=dict)
    def post(self,request):
        s=PasswordResetConfirmSerializer(data=request.data); s.is_valid(raise_exception=True)
        try: uid,token=s.validated_data["token"].split(":",1); user=get_user_model().objects.get(pk=urlsafe_base64_decode(uid).decode())
        except Exception: return response.Response({"token":["Invalid or expired reset token."]},status=400)
        if not default_token_generator.check_token(user,token): return response.Response({"token":["Invalid or expired reset token."]},status=400)
        user.set_password(s.validated_data["password"]); user.save(update_fields=["password"]); return response.Response({"detail":"Password reset successfully."})
