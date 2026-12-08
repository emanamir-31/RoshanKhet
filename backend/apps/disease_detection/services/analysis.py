from dataclasses import replace

from django.core.exceptions import ImproperlyConfigured
from ..models import DiseaseScan
from .class_mapping import resolve_disease_reference
from .inference import get_prediction_service
from .quality_validation import get_screening_provider

class SavedScanAnalysisError(Exception):
    """A valid upload was retained, but processing could not finish."""

    def __init__(self, scan, *, configuration_error=False):
        super().__init__("Analysis failed after the scan upload was saved.")
        self.scan = scan
        self.configuration_error = configuration_error


def analyze(*, farmer, image, capture_source, crop=None, latitude=None, longitude=None):
    # Commit the valid upload before calling external verification or loading ML.
    # Keep it outside the inference transaction so later failures retain the row.
    scan = DiseaseScan.objects.create(
        farmer=farmer, crop=crop, image=image, capture_source=capture_source,
        latitude=latitude, longitude=longitude, is_valid_image=False,
        inference_status="UNCLASSIFIED", rejection_code="ANALYSIS_PROCESSING",
        rejection_reason="Photo saved. Analysis has not completed yet.",
    )
    try:
        provider = get_prediction_service()
        screening = get_screening_provider().screen(image)
        if screening.accepted and screening.wheat_validated is not True:
            screening = replace(
                screening,
                rejection_code=screening.rejection_code or "WHEAT_VALIDATION_UNAVAILABLE",
                rejection_reason=screening.rejection_reason or "Wheat verification is currently unavailable. A diagnosis cannot be provided until this service is available.",
            )
        result = provider.predict(image) if screening.accepted and screening.wheat_validated is True else None
        disease = None
        if result and result.accepted:
            disease = resolve_disease_reference(
                result.predicted_disease_code,
                crop_type=crop.crop_type if crop is not None else None,
            )
        scan.disease = disease
        scan.predicted_disease = result.predicted_disease_name if result else None
        scan.prediction_label = result.predicted_disease_code if result else None
        scan.confidence = result.confidence if result else None
        scan.crop_detected = screening.crop_detected
        scan.crop_confidence = screening.crop_confidence
        scan.severity = result.severity if disease else ""
        scan.is_valid_image = screening.accepted
        scan.rejection_code = screening.rejection_code or (result.rejection_code if result else "")
        scan.rejection_reason = screening.rejection_reason or (result.rejection_reason if result else "")
        scan.model_version = provider.model_version
        scan.inference_status = result.inference_status if result else "UNCLASSIFIED"
        scan.decision_threshold = result.decision_threshold if result else None
        scan.alternatives = list(result.alternatives) if result else []
        scan.save()
        return scan
    except Exception as exc:
        # Never expose a partially computed prediction as a completed diagnosis.
        scan.disease = None
        scan.predicted_disease = None
        scan.prediction_label = None
        scan.confidence = None
        scan.severity = ""
        scan.is_valid_image = False
        scan.inference_status = "UNCLASSIFIED"
        scan.rejection_code = "ANALYSIS_FAILED"
        scan.rejection_reason = "Photo saved, but analysis could not complete. The image remains available in scan history."
        scan.alternatives = []
        scan.save()
        raise SavedScanAnalysisError(scan, configuration_error=isinstance(exc, ImproperlyConfigured)) from exc
