from collections import Counter
from django.db import transaction
from .models import CropHealthReport
@transaction.atomic
def generate_report(crop):
    scans=list(crop.disease_scans.filter(is_valid_image=True)); total=len(scans); diseased=sum(bool(x.predicted_disease and x.predicted_disease.lower()!="healthy") for x in scans); healthy=total-diseased; pct=round(diseased*100/total,2) if total else 0; dominant=Counter(x.predicted_disease for x in scans if x.predicted_disease and x.predicted_disease.lower()!="healthy").most_common(1); max_severity=max((x.severity for x in scans),key=lambda s:{"":0,"LOW":1,"MODERATE":2,"HIGH":3,"CRITICAL":4}.get(s,0),default="LOW")
    return CropHealthReport.objects.create(crop=crop,total_observations=total,healthy_observations=healthy,diseased_observations=diseased,estimated_affected_percentage=pct,dominant_disease=dominant[0][0] if dominant else "",risk_level=max_severity or "LOW")
