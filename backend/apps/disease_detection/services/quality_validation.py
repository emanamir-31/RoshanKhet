from dataclasses import dataclass

import numpy as np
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
    """Rejects near-uniform images before inference; class thresholds handle uncertainty."""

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


def get_screening_provider():
    return PixelQualityScreeningProvider()
