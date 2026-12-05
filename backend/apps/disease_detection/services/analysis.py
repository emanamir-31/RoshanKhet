from dataclasses import replace

from django.db import transaction
from ..models import DiseaseScan
from .class_mapping import resolve_disease_reference
from .inference import get_prediction_service
from .quality_validation import get_screening_provider

@transaction.atomic
def analyze(*,farmer,image,capture_source,crop=None,latitude=None,longitude=None):
    provider=get_prediction_service(); screening=get_screening_provider().screen(image)
    # A closed-set disease classifier cannot establish that its input is wheat.
    # Only an explicit positive result from the separate relevance validator may
    # become a diagnosis. The unavailable fallback is therefore uncertain.
    if screening.accepted and screening.wheat_validated is not True:
        screening=replace(
            screening,
            rejection_code=screening.rejection_code or "WHEAT_VALIDATION_UNAVAILABLE",
            rejection_reason=screening.rejection_reason or "Wheat verification is currently unavailable. A diagnosis cannot be provided until this service is available.",
        )
    result=provider.predict(image) if screening.accepted and screening.wheat_validated is True else None
    disease=None
    if result and result.accepted:
        disease=resolve_disease_reference(
            result.predicted_disease_code,
            crop_type=crop.crop_type if crop is not None else None,
        )
    return DiseaseScan.objects.create(
        farmer=farmer,crop=crop,image=image,capture_source=capture_source,latitude=latitude,longitude=longitude,
        disease=disease,predicted_disease=result.predicted_disease_name if result else None,prediction_label=result.predicted_disease_code if result else None,
        confidence=result.confidence if result else None,crop_detected=screening.crop_detected,crop_confidence=screening.crop_confidence,
        severity=result.severity if disease else "",is_valid_image=screening.accepted,rejection_code=screening.rejection_code or (result.rejection_code if result else ""),
        rejection_reason=screening.rejection_reason or (result.rejection_reason if result else ""),model_version=provider.model_version,
        inference_status=result.inference_status if result else "UNCLASSIFIED",decision_threshold=result.decision_threshold if result else None,
        alternatives=list(result.alternatives) if result else [],
    )
