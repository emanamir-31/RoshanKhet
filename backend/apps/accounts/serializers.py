from rest_framework import serializers
from .models import User
from common.image_validation import validate_image
from common.validators import validate_coordinates
class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model=User; fields=("public_id","email","email_verified","is_active","full_name","phone","role","profile_image","city","district","province","country","latitude","longitude","last_seen","date_joined","created_at","updated_at"); read_only_fields=("public_id","email","email_verified","is_active","role","last_seen","date_joined","created_at","updated_at")
    def validate_phone(self,value): return value or None
    def validate_profile_image(self,value): return validate_image(value)
    def validate(self,data):
        validate_coordinates(data.get("latitude",getattr(self.instance,"latitude",None)),data.get("longitude",getattr(self.instance,"longitude",None))); return data
class OnboardSerializer(serializers.Serializer):
    full_name=serializers.CharField(max_length=150)
    role=serializers.ChoiceField(choices=(User.Role.FARMER,User.Role.BUYER),default=User.Role.FARMER)
    phone=serializers.CharField(max_length=30,allow_blank=True,required=False)
    city=serializers.CharField(max_length=100,allow_blank=True,required=False)
    district=serializers.CharField(max_length=100,allow_blank=True,required=False)
    province=serializers.CharField(max_length=100,allow_blank=True,required=False)
    country=serializers.CharField(max_length=100,default="Pakistan")
    def validate_phone(self,value): return value or None
