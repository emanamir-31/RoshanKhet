import pytest


@pytest.fixture
def development_payment_settings(settings):
    """Opt in explicitly when testing the development-only mock payment flow."""
    settings.DEBUG = True
    settings.ALLOW_MOCK_PROVIDERS = True
    settings.PAYMENT_PROVIDER = "mock"

from apps.disease_detection.services.prediction import PredictionResult
from apps.disease_detection.services.quality_validation import ScreeningResult


class TestPredictionProvider:
    model_version = "test-fixture-v1"

    def predict(self, image):
        return PredictionResult(
            accepted=True,
            predicted_disease_code="LEAF_RUST",
            predicted_disease_name="Leaf Rust",
            confidence=0.91,
        )


class TestScreeningProvider:
    def screen(self, image):
        name = getattr(image, "name", "").lower()
        if "blurry" in name:
            return ScreeningResult(False, rejection_code="IMAGE_BLURRY", rejection_reason="The image is too blurry.")
        return ScreeningResult(True, crop_detected="Wheat", crop_confidence=0.97, wheat_validated=True)


@pytest.fixture(autouse=True)
def isolated_disease_test_doubles(settings, monkeypatch, request):
    """Keep deterministic test doubles in tests, never in application code."""
    settings.AI_INFERENCE_PROVIDER = "tflite"
    # Tests must never send notifications to real registered devices.
    settings.PUSH_PROVIDER = "mock"
    # Test runs must never send real images to a paid external API, even if a
    # developer configured credentials in the ignored local .env file.
    settings.WHEAT_VALIDATION_PROVIDER = "unavailable"
    settings.GEMINI_API_KEY = ""
    if request.path.name in {"test_tflite_disease_provider.py", "test_disease_class_mapping.py"}:
        return
    monkeypatch.setattr("apps.disease_detection.services.analysis.get_prediction_service", lambda: TestPredictionProvider())
    monkeypatch.setattr("apps.disease_detection.services.analysis.get_screening_provider", lambda: TestScreeningProvider())
