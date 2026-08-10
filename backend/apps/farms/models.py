import uuid
from django.conf import settings
from django.db import models
class Farm(models.Model):
    class AreaUnit(models.TextChoices): ACRE="ACRE","Acre"; HECTARE="HECTARE","Hectare"; KANAL="KANAL","Kanal"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); owner=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="farms")
    name=models.CharField(max_length=150); area=models.DecimalField(max_digits=12,decimal_places=2); area_unit=models.CharField(max_length=10,choices=AreaUnit,default=AreaUnit.ACRE)
    city=models.CharField(max_length=100,blank=True); district=models.CharField(max_length=100); province=models.CharField(max_length=100); latitude=models.DecimalField(max_digits=9,decimal_places=6,null=True,blank=True); longitude=models.DecimalField(max_digits=9,decimal_places=6,null=True,blank=True); boundary_data=models.JSONField(null=True,blank=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    def __str__(self): return self.name
    class Meta: ordering=("-created_at",)
