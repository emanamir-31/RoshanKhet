from dataclasses import dataclass, field


@dataclass(frozen=True)
class PredictionResult:
    accepted: bool
    predicted_disease_code: str | None
    predicted_disease_name: str | None
    confidence: float | None
    crop_detected: str = "Wheat"
    crop_confidence: float | None = None
    severity: str = "MODERATE"
    rejection_code: str = ""
    rejection_reason: str = ""
    decision_threshold: float | None = None
    alternatives: tuple[dict, ...] = field(default_factory=tuple)

    @property
    def inference_status(self):
        return "CLASSIFIED" if self.accepted else "UNCLASSIFIED"
