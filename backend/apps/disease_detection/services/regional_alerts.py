from django.db.models import Count
from django.utils import timezone
from datetime import timedelta
from apps.disease_detection.models import DiseaseScan
class RegionalDiseaseAggregationService:
    """Aggregates evidence only; configured human-approved thresholds must decide whether to create alerts."""
    def aggregate(self,days=7):
        return DiseaseScan.objects.filter(is_valid_image=True,created_at__gte=timezone.now()-timedelta(days=days)).values("crop__farm__district","crop__farm__city","prediction_label").annotate(diagnoses=Count("id"))
