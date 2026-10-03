from dataclasses import dataclass, field


@dataclass(frozen=True)
class PredictionResult:
    accepted: bool
    crop_detected: str = "Wheat"
    crop_confidence: float | None = 0.97
    predicted_disease_code: str | None = "LEAF_RUST"
    predicted_disease_name: str | None = "Leaf Rust"
    confidence: float | None = 0.94
    severity: str = "MODERATE"
    rejection_code: str = ""
    rejection_reason: str = ""
    decision_threshold: float | None = None
    alternatives: tuple[dict, ...] = field(default_factory=tuple)

    @property
    def inference_status(self):
        return "ACCEPTED" if self.accepted else "UNCERTAIN"
