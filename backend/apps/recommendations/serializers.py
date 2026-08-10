from rest_framework import serializers
from .models import Disease,DiseaseRecommendation
class RecommendationSerializer(serializers.ModelSerializer):
    class Meta: model=DiseaseRecommendation; fields=("public_id","description","prevention","management","treatment","urgency","notes","created_at","updated_at")
class DiseaseSerializer(serializers.ModelSerializer):
    recommendation=RecommendationSerializer(read_only=True)
    class Meta: model=Disease; fields=("public_id","name","slug","code","crop_type","description","symptoms","causes","recommendation","created_at","updated_at")
