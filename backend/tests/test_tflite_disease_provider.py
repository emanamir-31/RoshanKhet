from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path
from unittest.mock import patch

import numpy as np
import pytest
from django.core.exceptions import ImproperlyConfigured
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import override_settings
from PIL import Image
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.crops.models import Crop
from apps.disease_detection.models import DiseaseScan
from apps.disease_detection.services.inference import _tflite_predictor
from apps.disease_detection.services.prediction import PredictionResult
from apps.disease_detection.services.quality_validation import ScreeningResult
from apps.disease_detection.services.tflite_provider import TFLiteDiseasePredictor
from apps.farms.models import Farm


pytestmark = pytest.mark.django_db
MODEL_DIR = Path(__file__).resolve().parents[1] / "models" / "disease"


def provider():
    return TFLiteDiseasePredictor(
        MODEL_DIR / "roshan_khet_disease_optimized.tflite",
        MODEL_DIR / "deployment_manifest.json",
        MODEL_DIR / "disease_decision_config.json",
    )


def jpeg_bytes(color=(80, 140, 60)):
    output = BytesIO()
    Image.new("RGB", (320, 240), color).save(output, "JPEG")
    return output.getvalue()


def detailed_jpeg_bytes():
    rows, columns = np.indices((240, 320))
    pixels = ((rows // 20) + (columns // 20)) % 2
    rgb = np.stack((pixels * 160 + 30, pixels * 90 + 70, pixels * 120 + 40), axis=-1).astype(np.uint8)
    output = BytesIO()
    Image.fromarray(rgb, "RGB").save(output, "JPEG")
    return output.getvalue()


def test_preprocessing_is_rgb_224_float32_without_extra_normalization():
    sample = provider().prepare_image(BytesIO(jpeg_bytes((64, 128, 192))))
    assert sample.shape == (1, 224, 224, 3)
    assert sample.dtype == np.float32
    assert sample.max() > 1.0


def test_class_mapping_threshold_decisions_and_top_three():
    predictor = provider()
    probabilities = np.zeros(15, dtype=np.float32)
    probabilities[predictor.classes.index("Brown Rust")] = 0.8
    accepted = predictor.decide(probabilities)
    assert accepted.accepted and accepted.predicted_disease_code == "LEAF_RUST"

    probabilities[predictor.classes.index("Brown Rust")] = 0.5
    uncertain = predictor.decide(probabilities)
    assert not uncertain.accepted and uncertain.rejection_code == "LOW_CONFIDENCE"
    assert len(uncertain.alternatives) == 3

    probabilities[:] = 0
    probabilities[predictor.classes.index("Black Rust")] = 0.99
    unsupported = predictor.decide(probabilities)
    assert not unsupported.accepted and unsupported.decision_threshold is None


def test_missing_model_is_a_controlled_configuration_error(tmp_path):
    with pytest.raises(ImproperlyConfigured, match="artifact is missing"):
        TFLiteDiseasePredictor(
            tmp_path / "missing.tflite",
            MODEL_DIR / "deployment_manifest.json",
            MODEL_DIR / "disease_decision_config.json",
        )


def test_one_interpreter_handles_simultaneous_requests_safely():
    predictor = provider()

    def run(_):
        return predictor.predict(BytesIO(jpeg_bytes())).predicted_disease_code

    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(run, range(4)))
    assert len(set(results)) == 1


@override_settings(
    AI_INFERENCE_PROVIDER="tflite",
    ALLOW_MOCK_PROVIDERS=False,
    DISEASE_MODEL_PATH=str(MODEL_DIR / "roshan_khet_disease_optimized.tflite"),
    DISEASE_MODEL_MANIFEST_PATH=str(MODEL_DIR / "deployment_manifest.json"),
    DISEASE_DECISION_CONFIG_PATH=str(MODEL_DIR / "disease_decision_config.json"),
)
def test_real_model_api_persists_scan_and_history(tmp_path, settings):
    settings.MEDIA_ROOT = tmp_path
    _tflite_predictor.cache_clear()
    farmer = User.objects.create_user(email="model-farmer@example.com", full_name="Model Farmer", role="FARMER")
    farm = Farm.objects.create(owner=farmer, name="Model Farm", area="2", area_unit="ACRE", city="Lahore", district="Lahore", province="Punjab")
    crop = Crop.objects.create(farm=farm, crop_type="Wheat", variety="Test")
    client = APIClient()
    client.force_authenticate(farmer)
    image = SimpleUploadedFile("wheat.jpg", detailed_jpeg_bytes(), content_type="image/jpeg")

    response = client.post("/api/disease-detection/analyze/", {"crop": str(crop.public_id), "capture_source": "GALLERY", "image": image}, format="multipart")

    assert response.status_code in (200, 201)
    assert response.data["status"] in ("accepted", "uncertain")
    scan = DiseaseScan.objects.get(public_id=response.data["scan"]["public_id"])
    assert scan.model_version == "1.0.0"
    assert scan.inference_status in ("ACCEPTED", "UNCERTAIN")
    history = client.get("/api/disease-detection/history/")
    assert history.status_code == 200
    assert history.data["results"][0]["public_id"] == str(scan.public_id)
    _tflite_predictor.cache_clear()


def test_unverified_wheat_image_consumes_bytes_but_cannot_be_hard_diagnosed(tmp_path, settings):
    settings.MEDIA_ROOT = tmp_path
    farmer = User.objects.create_user(email="safe-model@example.com", full_name="Safe Model", role="FARMER")
    client = APIClient()
    client.force_authenticate(farmer)
    consumed = {}

    class AcceptedPredictor:
        model_version = "real-test-v1"

        def predict(self, image):
            image.seek(0)
            consumed["bytes"] = image.read()
            image.seek(0)
            return PredictionResult(
                accepted=True,
                predicted_disease_code="LEAF_RUST",
                predicted_disease_name="Brown Rust",
                confidence=0.99,
                decision_threshold=0.71,
            )

    class QualityOnlyScreening:
        def screen(self, image):
            return ScreeningResult(True, wheat_validated=False)

    image_bytes = detailed_jpeg_bytes()
    upload = SimpleUploadedFile("unknown-scene.jpg", image_bytes, content_type="image/jpeg")
    with patch("apps.disease_detection.services.analysis.get_prediction_service", return_value=AcceptedPredictor()), patch(
        "apps.disease_detection.services.analysis.get_screening_provider", return_value=QualityOnlyScreening()
    ):
        response = client.post(
            "/api/disease-detection/analyze/",
            {"capture_source": "GALLERY", "image": upload},
            format="multipart",
        )

    assert response.status_code == 200
    assert response.data["status"] == "uncertain"
    assert response.data["accepted"] is False
    assert response.data["code"] == "WHEAT_NOT_VERIFIED"
    assert consumed["bytes"] == image_bytes
    scan = DiseaseScan.objects.get(public_id=response.data["scan"]["public_id"])
    assert scan.model_version == "real-test-v1"
    assert float(scan.confidence) == pytest.approx(0.99)
    assert scan.disease is None
    assert response.data["scan"]["recommendation"] is None


def test_mock_provider_requires_explicit_permission(settings):
    from apps.disease_detection.services.inference import get_prediction_service

    settings.AI_INFERENCE_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = False
    with pytest.raises(ImproperlyConfigured, match="development-only"):
        get_prediction_service()
