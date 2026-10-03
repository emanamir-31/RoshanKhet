from django.db import transaction
from rest_framework.exceptions import ValidationError
from apps.recommendations.models import Disease
from ..models import DiseaseScan
from .inference import get_prediction_service
from .quality_validation import get_screening_provider

@transaction.atomic
def analyze(*,farmer,image,capture_source,crop=None,latitude=None,longitude=None):
    provider=get_prediction_service(); screening=get_screening_provider().screen(image); result=provider.predict(image) if screening.accepted else None
    disease=None
    if screening.accepted and result.accepted:
        diseases=Disease.objects.filter(code=result.predicted_disease_code,is_active=True)
        if crop is not None: diseases=diseases.filter(crop_type__iexact=crop.crop_type)
        disease=diseases.first()
        if not disease: raise ValidationError({"detail":"The prediction class is not configured in disease reference data."})
    return DiseaseScan.objects.create(
        farmer=farmer,crop=crop,image=image,capture_source=capture_source,latitude=latitude,longitude=longitude,
        disease=disease,predicted_disease=result.predicted_disease_name if result else None,prediction_label=result.predicted_disease_code if result else None,
        confidence=result.confidence if disease else None,crop_detected=screening.crop_detected,crop_confidence=screening.crop_confidence,
        severity=result.severity if disease else "",is_valid_image=screening.accepted,rejection_code=screening.rejection_code,
        rejection_reason=screening.rejection_reason or (result.rejection_reason if result else ""),model_version=provider.model_version,
        inference_status=result.inference_status if result else "UNCERTAIN",decision_threshold=result.decision_threshold if result else None,
        alternatives=list(result.alternatives) if result else [],
    )
