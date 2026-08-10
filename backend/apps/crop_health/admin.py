from django.contrib import admin
from .models import CropHealthReport
@admin.register(CropHealthReport)
class ReportAdmin(admin.ModelAdmin): list_display=("crop","total_observations","estimated_affected_percentage","risk_level","generated_at"); list_filter=("risk_level",); search_fields=("crop__crop_type","crop__farm__name")
