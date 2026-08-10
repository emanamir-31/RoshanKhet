from dataclasses import dataclass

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

def get_prediction_service(): return DeterministicMockDiseasePredictor()
