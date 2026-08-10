from django.contrib import admin
from .models import Disease,DiseaseRecommendation
@admin.register(Disease)
class DiseaseAdmin(admin.ModelAdmin): list_display=("name","code","crop_type","is_active","updated_at"); search_fields=("name","code","description"); list_filter=("crop_type","is_active"); readonly_fields=("public_id","created_at","updated_at")
@admin.register(DiseaseRecommendation)
class RecommendationAdmin(admin.ModelAdmin): list_display=("disease","urgency","updated_at"); search_fields=("disease__name",); list_filter=("urgency",); readonly_fields=("public_id","created_at","updated_at")
