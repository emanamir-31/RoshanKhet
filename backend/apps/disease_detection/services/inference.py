from dataclasses import dataclass
from django.conf import settings
from django.core.exceptions import ImproperlyConfigured

@dataclass(frozen=True)
class PredictionResult:
    accepted: bool
    crop_detected: str = "Wheat"
    crop_confidence: float | None = 0.97
    predicted_disease_code: str | None = "LEAF_RUST"
    confidence: float | None = 0.94
    severity: str = "MODERATE"
    rejection_code: str = ""
    rejection_reason: str = ""

class DiseasePredictionService:
    """Replaceable inference contract for a local model or remote AI service."""
    model_version="abstract"
    def predict(self,image) -> PredictionResult: raise NotImplementedError

class DeterministicMockDiseasePredictor(DiseasePredictionService):
    """Development-only deterministic classifier. It does not load or emulate MobileNetV3."""
    model_version="mock-dev-v1"
    def predict(self,image) -> PredictionResult:
        return PredictionResult(True)

class MobileNetV3DiseasePredictor(DiseasePredictionService):
    """Production adapter boundary. Model loading is intentionally unavailable until an artifact is supplied."""
    model_version="mobilenetv3-unconfigured"
    def predict(self,image) -> PredictionResult:
        raise ImproperlyConfigured("MobileNetV3 inference requires a configured model artifact and class mapping.")


def get_prediction_service():
    provider=getattr(settings,"AI_INFERENCE_PROVIDER","unconfigured").lower()
    if provider=="mock":
        if not getattr(settings,"ALLOW_MOCK_PROVIDERS",False):
            raise ImproperlyConfigured("The mock disease predictor is development-only.")
        return DeterministicMockDiseasePredictor()
    if provider=="mobilenetv3": return MobileNetV3DiseasePredictor()
    raise ImproperlyConfigured(f"Unsupported disease inference provider: {provider}")
