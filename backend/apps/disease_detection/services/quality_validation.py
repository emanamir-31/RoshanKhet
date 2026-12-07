from dataclasses import dataclass

import numpy as np
from django.conf import settings
from django.core.exceptions import ImproperlyConfigured
from PIL import Image


@dataclass(frozen=True)
class ScreeningResult:
    accepted: bool
    crop_detected: str = ""
    crop_confidence: float | None = None
    # None means this quality-only provider did not perform wheat/OOD
    # classification. False is reserved for an explicit non-wheat result.
    wheat_validated: bool | None = None
    rejection_code: str = ""
    rejection_reason: str = ""


class ImageScreeningProvider:
    def screen(self, image) -> ScreeningResult:
        raise NotImplementedError


class PixelQualityScreeningProvider(ImageScreeningProvider):
    """Rejects near-uniform images before wheat relevance validation."""

    def screen(self, image):
        position = image.tell() if hasattr(image, "tell") else None
        try:
            if hasattr(image, "seek"):
                image.seek(0)
            with Image.open(image) as opened:
                gray = np.asarray(opened.convert("L").resize((224, 224)), dtype=np.float32)
        finally:
            if position is not None and hasattr(image, "seek"):
                image.seek(position)
        contrast = float(gray.std())
        if contrast < 8.0:
            return ScreeningResult(
                False,
                crop_confidence=None,
                rejection_code="IMAGE_LOW_INFORMATION",
                rejection_reason="The image has too little visible detail. Retake it in good light with the affected wheat area in focus.",
            )
        # This quality check is not a wheat/non-wheat or OOD detector.
        return ScreeningResult(True, crop_confidence=None, wheat_validated=None)


@dataclass(frozen=True)
class WheatRelevanceResult:
    """Result from a local or hosted wheat relevance provider.

    ``is_wheat=None`` means wheat relevance was not established. It must not
    be interpreted as a positive wheat result.
    """

    is_wheat: bool | None
    confidence: float | None = None
    model_version: str = ""
    unavailable: bool = False


class WheatRelevanceValidator:
    """Pluggable boundary for local or hosted wheat relevance classification."""

    def validate(self, image) -> WheatRelevanceResult:
        raise NotImplementedError


class UnavailableWheatRelevanceValidator(WheatRelevanceValidator):
    """Safe fallback while no wheat relevance provider is configured."""

    def validate(self, image):
        return WheatRelevanceResult(is_wheat=None, unavailable=True)


class CompositeImageScreeningProvider(ImageScreeningProvider):
    def __init__(self, quality_validator=None, wheat_validator=None):
        self.quality_validator = quality_validator or PixelQualityScreeningProvider()
        self.wheat_validator = wheat_validator or UnavailableWheatRelevanceValidator()

    def screen(self, image):
        quality = self.quality_validator.screen(image)
        if not quality.accepted:
            return quality
        wheat = self.wheat_validator.validate(image)
        if wheat.is_wheat is False:
            return ScreeningResult(
                False,
                crop_detected="Not wheat",
                crop_confidence=wheat.confidence,
                wheat_validated=False,
                rejection_code="NOT_WHEAT",
                rejection_reason="This image doesn't appear suitable for wheat disease detection. Please take a clear photo of the wheat plant or affected leaf.",
            )
        rejection_code = ""
        rejection_reason = ""
        if wheat.is_wheat is None:
            if wheat.unavailable:
                rejection_code = "WHEAT_VALIDATION_UNAVAILABLE"
                rejection_reason = "Wheat verification is currently unavailable. A diagnosis cannot be provided until this service is available."
            else:
                rejection_code = "WHEAT_VALIDATION_UNCERTAIN"
                rejection_reason = "We could not verify that this photo shows wheat. Include the head, leaves and stem in a clear photo. For a photo of a screen, upload the original image from your gallery or reduce glare and screen patterns."
        return ScreeningResult(
            True,
            crop_detected="Wheat" if wheat.is_wheat is True else "",
            crop_confidence=wheat.confidence,
            wheat_validated=wheat.is_wheat,
            rejection_code=rejection_code,
            rejection_reason=rejection_reason,
        )


def get_screening_provider():
    provider = settings.WHEAT_VALIDATION_PROVIDER.lower()
    if provider == "gemini":
        from .gemini_wheat_validation import GeminiWheatRelevanceValidator

        validator = GeminiWheatRelevanceValidator()
    elif provider == "unavailable":
        validator = UnavailableWheatRelevanceValidator()
    else:
        raise ImproperlyConfigured("Unsupported wheat validation provider.")
    return CompositeImageScreeningProvider(wheat_validator=validator)
