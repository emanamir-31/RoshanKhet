from django.contrib.auth import authenticate
from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken
from .models import User
class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model=User; fields=("public_id","email","full_name","phone","role","profile_image","city","district","province","country","latitude","longitude","date_joined","created_at","updated_at"); read_only_fields=("public_id","email","role","date_joined","created_at","updated_at")
    def validate_phone(self,value): return value or None
class RegisterSerializer(serializers.ModelSerializer):
    password=serializers.CharField(write_only=True,min_length=8)
    role=serializers.ChoiceField(choices=(User.Role.FARMER,User.Role.BUYER),default=User.Role.FARMER)
    class Meta: model=User; fields=("public_id","email","password","full_name","phone","role","city","district","province","country","latitude","longitude"); read_only_fields=("public_id",)
    def validate_email(self,value):
        value=value.strip().lower()
        if User.objects.filter(email__iexact=value).exists(): raise serializers.ValidationError("A user with this email already exists.")
        return value
    def validate_phone(self,value): return value or None
    def create(self,data): return User.objects.create_user(**data)
class LoginSerializer(serializers.Serializer):
    email=serializers.EmailField(); password=serializers.CharField(write_only=True)
    def validate(self,data):
        user=authenticate(request=self.context.get("request"),email=data["email"].strip().lower(),password=data["password"])
        if not user or not user.is_active: raise serializers.ValidationError("Invalid email or password.")
        refresh=RefreshToken.for_user(user); return {"access":str(refresh.access_token),"refresh":str(refresh),"user":UserSerializer(user).data}
class LogoutSerializer(serializers.Serializer): refresh=serializers.CharField()
class PasswordResetRequestSerializer(serializers.Serializer): email=serializers.EmailField()
class PasswordResetConfirmSerializer(serializers.Serializer):
    token=serializers.CharField(); password=serializers.CharField(min_length=8,write_only=True)
