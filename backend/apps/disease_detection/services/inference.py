from functools import lru_cache

from django.conf import settings
from django.core.exceptions import ImproperlyConfigured

from .prediction import PredictionResult
from .tflite_provider import TFLiteDiseasePredictor


class DiseasePredictionService:
    model_version = "abstract"

    def predict(self, image) -> PredictionResult:
        raise NotImplementedError


class DeterministicMockDiseasePredictor(DiseasePredictionService):
    """Development-only deterministic classifier; never allowed in production."""

    model_version = "mock-dev-v1"

    def predict(self, image) -> PredictionResult:
        return PredictionResult(True)


@lru_cache(maxsize=1)
def _tflite_predictor():
    return TFLiteDiseasePredictor(
        settings.DISEASE_MODEL_PATH,
        settings.DISEASE_MODEL_MANIFEST_PATH,
        settings.DISEASE_DECISION_CONFIG_PATH,
    )


def get_prediction_service():
    provider = getattr(settings, "AI_INFERENCE_PROVIDER", "unconfigured").lower()
    if provider == "mock":
        if not getattr(settings, "ALLOW_MOCK_PROVIDERS", False):
            raise ImproperlyConfigured("The mock disease predictor is development-only.")
        return DeterministicMockDiseasePredictor()
    if provider in {"tflite", "mobilenetv3"}:
        return _tflite_predictor()
    raise ImproperlyConfigured(f"Unsupported disease inference provider: {provider}")
