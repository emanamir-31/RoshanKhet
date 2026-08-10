from rest_framework import serializers
from apps.farms.models import Farm
from .models import Crop
class CropSerializer(serializers.ModelSerializer):
    farm=serializers.SlugRelatedField(slug_field="public_id",queryset=Farm.objects.all())
    class Meta: model=Crop; fields=("public_id","farm","crop_type","variety","sowing_date","expected_harvest_date","actual_harvest_date","status","created_at","updated_at"); read_only_fields=("public_id","created_at","updated_at")
    def validate_farm(self,farm):
        user=self.context["request"].user
        if user.role!="ADMIN" and farm.owner_id!=user.id: raise serializers.ValidationError("You do not own this farm.")
        return farm
    def validate(self,data):
        sow=data.get("sowing_date",getattr(self.instance,"sowing_date",None)); harvest=data.get("expected_harvest_date")
        if harvest and sow and harvest<sow: raise serializers.ValidationError({"expected_harvest_date":"Must be on or after sowing date."})
        return data
