from django.contrib import admin
from .models import DiseaseScan
@admin.register(DiseaseScan)
class DiseaseScanAdmin(admin.ModelAdmin): list_display=("public_id","farmer","crop","prediction_label","confidence","is_valid_image","rejection_code","model_version","created_at"); search_fields=("prediction_label","farmer__email","crop__crop_type"); list_filter=("is_valid_image","rejection_code","capture_source","model_version"); readonly_fields=("public_id","farmer","disease","predicted_disease","prediction_label","confidence","crop_detected","crop_confidence","is_valid_image","rejection_code","rejection_reason","model_version","created_at","updated_at")
