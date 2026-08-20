import uuid
from django.db import models
from apps.farms.models import Farm
class Crop(models.Model):
    class Status(models.TextChoices): PLANNED="PLANNED","Planned"; ACTIVE="ACTIVE","Active"; HARVESTED="HARVESTED","Harvested"; FAILED="FAILED","Failed"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); farm=models.ForeignKey(Farm,on_delete=models.CASCADE,related_name="crops"); crop_type=models.CharField(max_length=100); variety=models.CharField(max_length=100,blank=True); area=models.DecimalField(max_digits=12,decimal_places=2,null=True,blank=True); sowing_date=models.DateField(null=True,blank=True); expected_harvest_date=models.DateField(null=True,blank=True); actual_harvest_date=models.DateField(null=True,blank=True); status=models.CharField(max_length=12,choices=Status,default=Status.PLANNED); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    def __str__(self): return f"{self.crop_type} - {self.farm}"
    class Meta: constraints=[models.CheckConstraint(condition=models.Q(area__isnull=True)|models.Q(area__gt=0),name="crop_area_positive")]; indexes=[models.Index(fields=("farm","status"),name="crop_farm_status_idx"),models.Index(fields=("crop_type",),name="crop_type_idx")]; ordering=("-created_at",)
