from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path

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
