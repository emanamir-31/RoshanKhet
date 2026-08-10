from rest_framework import serializers
from .models import CropHealthReport
class CropHealthReportSerializer(serializers.ModelSerializer):
    crop=serializers.UUIDField(source="crop.public_id",read_only=True); estimate_disclaimer=serializers.SerializerMethodField()
    class Meta: model=CropHealthReport; fields=("public_id","crop","total_observations","healthy_observations","diseased_observations","estimated_affected_percentage","dominant_disease","risk_level","generated_at","estimate_disclaimer")
    def get_estimate_disclaimer(self,obj) -> str: return "Based only on available scan observations; not an exact measurement of the entire farm."
