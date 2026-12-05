from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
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
        MODEL_DIR / "roshan_khet_mobilenetv3.tflite",
        MODEL_DIR / "class_names.json",
        MODEL_DIR / "metadata.json",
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


def test_class_mapping_confidence_margin_decisions_and_top_three():
    predictor = provider()
    probabilities = np.full(15, 0.2 / 14, dtype=np.float32)
    probabilities[predictor.classes.index("Brown Rust")] = 0.8
    accepted = predictor.decide(probabilities)
    assert accepted.accepted and accepted.predicted_disease_code == "LEAF_RUST"
    assert accepted.severity == ""

    probabilities[:] = 0.49 / 14
    probabilities[predictor.classes.index("Brown Rust")] = 0.51
    classified = predictor.decide(probabilities)
    assert classified.accepted

    probabilities[:] = 0.51 / 14
    probabilities[predictor.classes.index("Brown Rust")] = 0.49
    uncertain = predictor.decide(probabilities)
    assert not uncertain.accepted and uncertain.rejection_code == "LOW_CONFIDENCE"
    assert len(uncertain.alternatives) == 3

    probabilities[:] = 0.36 / 14
    probabilities[predictor.classes.index("Black Rust")] = 0.64
    classified_black_rust = predictor.decide(probabilities)
    assert classified_black_rust.accepted
    assert classified_black_rust.decision_threshold == pytest.approx(0.50)


@pytest.mark.parametrize(
    ("top1", "top2", "accepted"),
    [(0.82, 0.08, True), (0.64, 0.18, True), (0.56, 0.20, True),
     (0.52, 0.49, False), (0.31, 0.27, False)],
)
def test_decision_examples_use_confidence_and_margin(top1, top2, accepted):
    predictor = provider()
    # The supplied 0.52/0.49 example totals 1.01 due to rounding; normalize it
    # to a valid probability vector while preserving its deliberately tiny gap.
    probabilities = np.zeros(15, dtype=np.float32)
    probabilities[0] = top1
    probabilities[1] = top2
    remainder = max(0.0, 1.0 - top1 - top2)
    probabilities[2:] = remainder / 13
    probabilities /= probabilities.sum()
    assert predictor.decide(probabilities).accepted is accepted


def test_two_different_images_reach_real_inference_as_different_tensors_and_vectors():
    predictor = provider()
    first_bytes = detailed_jpeg_bytes()
    rows, columns = np.indices((240, 320))
    second_pixels = np.stack(
        (((columns // 7) % 2) * 210 + 20, (columns + rows * 4) % 256, ((rows // 5) % 2) * 190 + 25),
        axis=-1,
    ).astype(np.uint8)
    output = BytesIO(); Image.fromarray(second_pixels, "RGB").save(output, "JPEG")
    second_bytes = output.getvalue()

    first_tensor = predictor.prepare_image(BytesIO(first_bytes))
    second_tensor = predictor.prepare_image(BytesIO(second_bytes))
    assert first_bytes != second_bytes
    assert not np.array_equal(first_tensor, second_tensor)

    vectors = []
    for tensor in (first_tensor, second_tensor):
        with predictor._lock:
            predictor.interpreter.set_tensor(predictor.input_info["index"], tensor)
            predictor.interpreter.invoke()
            vectors.append(predictor.interpreter.get_tensor(predictor.output_info["index"])[0].copy())
    assert not np.array_equal(vectors[0], vectors[1])
    for vector in vectors:
        result = predictor.decide(vector)
        index = int(np.argmax(vector))
        assert result.predicted_disease_name == predictor.classes[index]
        assert result.confidence == pytest.approx(float(vector[index]))


@override_settings(
    AI_INFERENCE_PROVIDER="tflite",
    ALLOW_MOCK_PROVIDERS=False,
    DISEASE_MODEL_PATH=str(MODEL_DIR / "roshan_khet_mobilenetv3.tflite"),
    DISEASE_CLASS_NAMES_PATH=str(MODEL_DIR / "class_names.json"),
    DISEASE_MODEL_METADATA_PATH=str(MODEL_DIR / "metadata.json"),
)
def test_two_real_api_requests_preserve_model_argmax_and_confidence(tmp_path, settings, monkeypatch):
    settings.MEDIA_ROOT = tmp_path
    _tflite_predictor.cache_clear()
    predictor = _tflite_predictor()
    verified = type("VerifiedWheat", (), {"screen": lambda self, image: ScreeningResult(True, wheat_validated=True)})()
    monkeypatch.setattr("apps.disease_detection.services.analysis.get_screening_provider", lambda: verified)
    first = detailed_jpeg_bytes()
    rows, columns = np.indices((240, 320))
    pixels = np.stack((((columns // 7) % 2) * 210 + 20, (columns + rows * 4) % 256, ((rows // 5) % 2) * 190 + 25), axis=-1).astype(np.uint8)
    output = BytesIO(); Image.fromarray(pixels, "RGB").save(output, "JPEG"); second = output.getvalue()
    farmer = User.objects.create_user(email="real-two-image-audit@example.com", role="FARMER")
    client = APIClient(); client.force_authenticate(farmer)

    for number, raw in enumerate((first, second), start=1):
        expected = predictor.predict(BytesIO(raw))
        response = client.post("/api/disease-detection/analyze/", {
            "capture_source": "GALLERY",
            "image": SimpleUploadedFile(f"audit-{number}.jpg", raw, content_type="image/jpeg"),
        }, format="multipart")
        assert response.status_code in (200, 201)
        scan = response.data["scan"]
        assert scan["predicted_disease"] == expected.predicted_disease_name
        assert float(scan["confidence"]) == pytest.approx(expected.confidence, abs=0.0001)
        print(json.dumps({"sha256": hashlib.sha256(raw).hexdigest(), "response": response.data}, default=str))
    _tflite_predictor.cache_clear()


def test_missing_model_is_a_controlled_configuration_error(tmp_path):
    with pytest.raises(ImproperlyConfigured, match="artifact is missing"):
        TFLiteDiseasePredictor(
            tmp_path / "missing.tflite",
            MODEL_DIR / "class_names.json",
            MODEL_DIR / "metadata.json",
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
    DISEASE_MODEL_PATH=str(MODEL_DIR / "roshan_khet_mobilenetv3.tflite"),
    DISEASE_CLASS_NAMES_PATH=str(MODEL_DIR / "class_names.json"),
    DISEASE_MODEL_METADATA_PATH=str(MODEL_DIR / "metadata.json"),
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
    assert response.data["status"] in ("diagnosed", "uncertain")
    scan = DiseaseScan.objects.get(public_id=response.data["scan"]["public_id"])
    assert scan.model_version == predictor_version()
    assert scan.inference_status in ("CLASSIFIED", "UNCLASSIFIED")
    history = client.get("/api/disease-detection/history/")
    assert history.status_code == 200
    assert history.data["results"][0]["public_id"] == str(scan.public_id)
    _tflite_predictor.cache_clear()


@override_settings(
    AI_INFERENCE_PROVIDER="tflite",
    DISEASE_MODEL_PATH=str(MODEL_DIR / "roshan_khet_mobilenetv3.tflite"),
    DISEASE_CLASS_NAMES_PATH=str(MODEL_DIR / "class_names.json"),
    DISEASE_MODEL_METADATA_PATH=str(MODEL_DIR / "metadata.json"),
)
def test_real_wheat_image_reaches_mapping_recommendation_and_flutter_contract(tmp_path, settings):
    settings.MEDIA_ROOT = tmp_path
    _tflite_predictor.cache_clear()
    farmer = User.objects.create_user(email="real-contract@example.com", role="FARMER")
    client = APIClient(); client.force_authenticate(farmer)
    image_path = MODEL_DIR.parents[2] / "mobile" / "assets" / "images" / "forum-wheat-leaf.jpg"
    upload = SimpleUploadedFile("forum-wheat-leaf.jpg", image_path.read_bytes(), content_type="image/jpeg")
    verified = type("VerifiedWheat", (), {"screen": lambda self, image: ScreeningResult(True, crop_detected="Wheat", crop_confidence=1.0, wheat_validated=True)})()
    with patch("apps.disease_detection.services.analysis.get_screening_provider", return_value=verified):
        response = client.post("/api/disease-detection/analyze/", {"capture_source": "GALLERY", "image": upload}, format="multipart")
    expected = _tflite_predictor().predict(BytesIO(image_path.read_bytes()))
    assert response.status_code == (201 if expected.accepted else 200)
    assert response.data["status"] == ("diagnosed" if expected.accepted else "uncertain")
    scan = response.data["scan"]
    assert scan["predicted_disease"] == expected.predicted_disease_name
    assert float(scan["confidence"]) == pytest.approx(expected.confidence, abs=0.0001)
    if expected.accepted:
        assert scan["disease"]["code"] == expected.predicted_disease_code
        if expected.predicted_disease_code != "HEALTHY":
            assert scan["recommendation"]["management"]
    _tflite_predictor.cache_clear()


def test_unverified_wheat_image_does_not_run_disease_inference(tmp_path, settings):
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
    assert response.data["diagnosis"] is None
    assert response.data["confidence"] is None
    assert response.data["accepted"] is False
    assert response.data["code"] == "WHEAT_VALIDATION_UNAVAILABLE"
    assert "currently unavailable" in response.data["message"]
    assert "take" not in response.data["message"].lower()
    assert consumed == {}
    scan = DiseaseScan.objects.get(public_id=response.data["scan"]["public_id"])
    assert scan.model_version == "real-test-v1"
    assert scan.confidence is None
    assert scan.disease is None
    assert response.data["scan"]["recommendation"] is None


def test_mock_provider_is_not_supported(settings):
    from apps.disease_detection.services.inference import get_prediction_service

    settings.AI_INFERENCE_PROVIDER = "mock"
    with pytest.raises(ImproperlyConfigured, match="Unsupported"):
        get_prediction_service()


def predictor_version():
    return "mobilenetv3-" + hashlib.sha256((MODEL_DIR / "roshan_khet_mobilenetv3.tflite").read_bytes()).hexdigest()[:12]


@pytest.mark.parametrize("classes", [["Aphid"] * 15, ["Aphid"], ["Unknown disease"] + json.loads((MODEL_DIR / "class_names.json").read_text())[1:]])
def test_invalid_candidate_classes_fail_before_inference(tmp_path, classes):
    class_names = tmp_path / "class_names.json"
    class_names.write_text(json.dumps(classes))
    with pytest.raises(ImproperlyConfigured):
        TFLiteDiseasePredictor(
            MODEL_DIR / "roshan_khet_mobilenetv3.tflite",
            class_names,
            MODEL_DIR / "metadata.json",
        )
