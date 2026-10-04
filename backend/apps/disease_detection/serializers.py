from rest_framework import serializers
from apps.crops.models import Crop
from apps.recommendations.serializers import DiseaseSerializer,RecommendationSerializer
from .models import DiseaseScan
from .services.image_validation import ImageValidationService
from drf_spectacular.utils import extend_schema_field
from common.validators import validate_coordinates

class DiseaseScanSerializer(serializers.ModelSerializer):
    crop=serializers.SlugRelatedField(slug_field="public_id",queryset=Crop.objects.select_related("farm"),required=False,allow_null=True); disease=DiseaseSerializer(read_only=True); recommendation=serializers.SerializerMethodField(); image_valid=serializers.BooleanField(source="is_valid_image",read_only=True)
    class Meta:
        model=DiseaseScan
        fields=("public_id","crop","image","disease","predicted_disease","prediction_label","confidence","severity","crop_detected","crop_confidence","image_valid","rejection_code","rejection_reason","inference_status","decision_threshold","alternatives","latitude","longitude","model_version","capture_source","created_at","updated_at","recommendation")
        read_only_fields=("public_id","disease","predicted_disease","prediction_label","confidence","severity","crop_detected","crop_confidence","image_valid","rejection_code","rejection_reason","inference_status","decision_threshold","alternatives","model_version","created_at","updated_at")
    def validate_image(self,value): return ImageValidationService.validate(value)
    def validate_crop(self,crop):
        if crop is not None and crop.farm.owner_id!=self.context["request"].user.id: raise serializers.ValidationError("You do not own this crop.")
        return crop
    def validate(self,data):
        validate_coordinates(data.get("latitude"),data.get("longitude")); return data
    @extend_schema_field(RecommendationSerializer(allow_null=True))
    def get_recommendation(self,obj):
        if obj.prediction_label == "HEALTHY": return None
        return RecommendationSerializer(obj.disease.recommendation).data if obj.disease and hasattr(obj.disease,"recommendation") else None
