from rest_framework import serializers
from .models import Farm
from common.validators import validate_coordinates
class FarmSerializer(serializers.ModelSerializer):
    class Meta: model=Farm; fields=("public_id","name","area","area_unit","city","district","province","latitude","longitude","boundary_data","created_at","updated_at"); read_only_fields=("public_id","created_at","updated_at")
    def validate_area(self,value):
        if value<=0: raise serializers.ValidationError("Must be greater than zero.")
        return value
    def validate(self,data):
        validate_coordinates(data.get("latitude",getattr(self.instance,"latitude",None)),data.get("longitude",getattr(self.instance,"longitude",None))); return data
