from django.db import models
import uuid
from django.utils import timezone
class Disease(models.Model):
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); name=models.CharField(max_length=150,unique=True); slug=models.SlugField(unique=True); code=models.CharField(max_length=50,unique=True,null=True,blank=True); crop_type=models.CharField(max_length=100,default="Wheat"); description=models.TextField(blank=True); symptoms=models.TextField(blank=True); causes=models.TextField(blank=True); is_active=models.BooleanField(default=True); created_at=models.DateTimeField(default=timezone.now,editable=False); updated_at=models.DateTimeField(auto_now=True)
    def __str__(self): return self.name
    class Meta: ordering=("crop_type","name")
class DiseaseRecommendation(models.Model):
    class Urgency(models.TextChoices): LOW="LOW","Low"; MODERATE="MODERATE","Moderate"; HIGH="HIGH","High"; CRITICAL="CRITICAL","Critical"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); disease=models.OneToOneField(Disease,on_delete=models.CASCADE,related_name="recommendation"); description=models.TextField(blank=True); prevention=models.TextField(blank=True); management=models.TextField(blank=True); treatment=models.TextField(blank=True); urgency=models.CharField(max_length=10,choices=Urgency,default=Urgency.LOW); notes=models.TextField(blank=True); created_at=models.DateTimeField(default=timezone.now,editable=False); updated_at=models.DateTimeField(auto_now=True)
