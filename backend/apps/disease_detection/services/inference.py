from functools import lru_cache

from django.conf import settings
from django.core.exceptions import ImproperlyConfigured

from .tflite_provider import TFLiteDiseasePredictor


@lru_cache(maxsize=1)
def _tflite_predictor():
    return TFLiteDiseasePredictor(
        settings.DISEASE_MODEL_PATH,
        settings.DISEASE_MODEL_MANIFEST_PATH,
        settings.DISEASE_DECISION_CONFIG_PATH,
        min_confidence=settings.DISEASE_MIN_CONFIDENCE,
        min_margin=settings.DISEASE_MIN_MARGIN,
    )


def get_prediction_service():
    provider = getattr(settings, "AI_INFERENCE_PROVIDER", "unconfigured").lower()
    if provider in {"tflite", "mobilenetv3"}:
        return _tflite_predictor()
    raise ImproperlyConfigured(f"Unsupported disease inference provider: {provider}")
