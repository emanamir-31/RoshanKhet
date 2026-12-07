from rest_framework import serializers
from apps.farms.models import Farm
from .models import Crop
class CropSerializer(serializers.ModelSerializer):
    farm=serializers.SlugRelatedField(slug_field="public_id",queryset=Farm.objects.all())
    class Meta: model=Crop; fields=("public_id","farm","crop_type","variety","area","sowing_date","expected_harvest_date","actual_harvest_date","status","created_at","updated_at"); read_only_fields=("public_id","created_at","updated_at")
    def validate_farm(self,farm):
        user=self.context["request"].user
        if user.role not in ("ADMIN", "SUPER_ADMIN") and farm.owner_id!=user.id: raise serializers.ValidationError("You do not own this farm.")
        return farm
    def validate(self,data):
        sow=data.get("sowing_date",getattr(self.instance,"sowing_date",None)); harvest=data.get("expected_harvest_date",getattr(self.instance,"expected_harvest_date",None)); actual=data.get("actual_harvest_date",getattr(self.instance,"actual_harvest_date",None)); farm=data.get("farm",getattr(self.instance,"farm",None)); area=data.get("area",getattr(self.instance,"area",None))
        if harvest and sow and harvest<sow: raise serializers.ValidationError({"expected_harvest_date":"Must be on or after sowing date."})
        if actual and sow and actual<sow: raise serializers.ValidationError({"actual_harvest_date":"Must be on or after sowing date."})
        if area is not None and area<=0: raise serializers.ValidationError({"area":"Must be greater than zero."})
        if area is not None and farm and area>farm.area: raise serializers.ValidationError({"area":"Crop area cannot exceed farm area."})
        return data
