from rest_framework import serializers
from .models import User
from common.image_validation import validate_image
from common.validators import normalize_phone, normalize_required_text, validate_coordinates
class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model=User; fields=("public_id","email","email_verified","is_active","full_name","phone","role","profile_image","city","district","province","country","latitude","longitude","last_seen","date_joined","created_at","updated_at"); read_only_fields=("public_id","email","email_verified","is_active","role","last_seen","date_joined","created_at","updated_at")
    def validate_full_name(self,value): return normalize_required_text(value,field="Full name",max_length=150)
    def validate_phone(self,value): return normalize_phone(value)
    def validate_city(self,value): return value.strip()
    def validate_district(self,value): return value.strip()
    def validate_province(self,value): return value.strip()
    def validate_country(self,value): return normalize_required_text(value,field="Country",max_length=100)
    def validate_profile_image(self,value): return validate_image(value)
    def validate(self,data):
        if "phone" in data:
            data["phone"] = normalize_phone(data["phone"])
        validate_coordinates(data.get("latitude",getattr(self.instance,"latitude",None)),data.get("longitude",getattr(self.instance,"longitude",None))); return data
class OnboardSerializer(serializers.Serializer):
    full_name=serializers.CharField(max_length=150)
    role=serializers.ChoiceField(choices=(User.Role.FARMER,User.Role.BUYER),default=User.Role.FARMER)
    phone=serializers.CharField(max_length=30,allow_blank=True,required=False)
    city=serializers.CharField(max_length=100,allow_blank=True,required=False)
    district=serializers.CharField(max_length=100,allow_blank=True,required=False)
    province=serializers.CharField(max_length=100,allow_blank=True,required=False)
    country=serializers.CharField(max_length=100,default="Pakistan")
    def validate_full_name(self,value): return normalize_required_text(value,field="Full name",max_length=150)
    def validate_phone(self,value): return normalize_phone(value, pakistani_mobile_only=True)
    def validate_city(self,value): return value.strip()
    def validate_district(self,value): return value.strip()
    def validate_province(self,value): return value.strip()
    def validate_country(self,value): return normalize_required_text(value,field="Country",max_length=100)
    def validate(self,data):
        if "phone" in data:
            data["phone"] = normalize_phone(data["phone"], pakistani_mobile_only=True)
        return data
