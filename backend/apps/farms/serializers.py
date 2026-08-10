from rest_framework import serializers
from .models import Farm
class FarmSerializer(serializers.ModelSerializer):
    class Meta: model=Farm; fields=("public_id","name","area","area_unit","city","district","province","latitude","longitude","boundary_data","created_at","updated_at"); read_only_fields=("public_id","created_at","updated_at")
