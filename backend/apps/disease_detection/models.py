import uuid
from django.db import models
from django.conf import settings
from apps.crops.models import Crop
from apps.recommendations.models import Disease
class DiseaseScan(models.Model):
    class Severity(models.TextChoices): LOW="LOW","Low"; MODERATE="MODERATE","Moderate"; HIGH="HIGH","High"; CRITICAL="CRITICAL","Critical"
    class CaptureSource(models.TextChoices): CAMERA="CAMERA","Camera"; GALLERY="GALLERY","Gallery"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); farmer=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="diagnoses",null=True,blank=True); crop=models.ForeignKey(Crop,on_delete=models.CASCADE,related_name="disease_scans",null=True,blank=True); image=models.ImageField(upload_to="disease_scans/%Y/%m/"); disease=models.ForeignKey(Disease,on_delete=models.SET_NULL,null=True,blank=True,related_name="diagnoses"); predicted_disease=models.CharField(max_length=150,null=True,blank=True); prediction_label=models.CharField(max_length=50,null=True,blank=True); confidence=models.DecimalField(max_digits=5,decimal_places=4,null=True,blank=True); severity=models.CharField(max_length=10,choices=Severity,blank=True); crop_detected=models.CharField(max_length=100,blank=True); crop_confidence=models.DecimalField(max_digits=5,decimal_places=4,null=True,blank=True); is_valid_image=models.BooleanField(default=False); rejection_code=models.CharField(max_length=30,blank=True); rejection_reason=models.CharField(max_length=255,blank=True); latitude=models.DecimalField(max_digits=9,decimal_places=6,null=True,blank=True); longitude=models.DecimalField(max_digits=9,decimal_places=6,null=True,blank=True); model_version=models.CharField(max_length=50,blank=True); capture_source=models.CharField(max_length=10,choices=CaptureSource); inference_status=models.CharField(max_length=12,choices=(("CLASSIFIED","Classified"),("UNCLASSIFIED","Unclassified")),default="CLASSIFIED"); decision_threshold=models.DecimalField(max_digits=5,decimal_places=4,null=True,blank=True); alternatives=models.JSONField(default=list,blank=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    class Meta: ordering=("-created_at",); indexes=[models.Index(fields=("farmer","created_at"),name="scan_farmer_created_idx"),models.Index(fields=("prediction_label",),name="scan_label_idx")]


class WheatVerification(models.Model):
    """One automatic crop decision for identical normalized pixels and policy.

    No image, filename, user identifier or API credential is retained here.
    """

    fingerprint = models.CharField(max_length=64, primary_key=True)
    classification = models.CharField(max_length=9, choices=(('WHEAT', 'Wheat'), ('NOT_WHEAT', 'Not wheat'), ('UNCERTAIN', 'Uncertain')))
    model_version = models.CharField(max_length=100)
    created_at = models.DateTimeField(auto_now_add=True)
