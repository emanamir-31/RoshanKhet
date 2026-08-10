import uuid
from django.db import models
from apps.crops.models import Crop
class CropHealthReport(models.Model):
    class Risk(models.TextChoices): LOW="LOW","Low"; MODERATE="MODERATE","Moderate"; HIGH="HIGH","High"; CRITICAL="CRITICAL","Critical"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); crop=models.ForeignKey(Crop,on_delete=models.CASCADE,related_name="health_reports"); total_observations=models.PositiveIntegerField(default=0); healthy_observations=models.PositiveIntegerField(default=0); diseased_observations=models.PositiveIntegerField(default=0); estimated_affected_percentage=models.DecimalField(max_digits=5,decimal_places=2,default=0); dominant_disease=models.CharField(max_length=150,blank=True); risk_level=models.CharField(max_length=10,choices=Risk,default=Risk.LOW); generated_at=models.DateTimeField(auto_now_add=True)
