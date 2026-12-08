import json
from io import BytesIO
from pathlib import Path
from unittest.mock import patch

import pytest
from django.core.exceptions import ImproperlyConfigured
from django.core.files.uploadedfile import SimpleUploadedFile
from django.core.management import call_command
from rest_framework.test import APIClient
from PIL import Image

from apps.accounts.models import User
from apps.disease_detection.services.class_mapping import (
    disease_code_for_model_label,
    resolve_disease_reference,
)
from apps.disease_detection.services.prediction import PredictionResult
from apps.disease_detection.services.quality_validation import ScreeningResult
from apps.recommendations.models import Disease


pytestmark = pytest.mark.django_db
CLASS_NAMES = Path(__file__).resolve().parents[1] / "models" / "disease" / "class_names.json"


@pytest.fixture(autouse=True)
def catalog():
    call_command("seed_initial_data", verbosity=0)


def test_every_deployed_model_class_resolves_to_an_active_reference():
    classes = json.loads(CLASS_NAMES.read_text(encoding="utf-8"))
    resolved = {label: resolve_disease_reference(disease_code_for_model_label(label)) for label in classes}
    assert len(resolved) == 15
    assert all(record.is_active and record.crop_type == "Wheat" for record in resolved.values())


def test_class_names_match_candidate_export_order():
    classes = json.loads(CLASS_NAMES.read_text(encoding="utf-8"))
    assert classes == [
        "Aphid", "Black Rust", "Blast", "Brown Rust", "Common Root Rot",
        "Fusarium Head Blight", "Healthy", "Leaf Blight", "Mildew", "Mite",
        "Septoria", "Smut", "Stem fly", "Tan spot", "Yellow Rust",
    ]


@pytest.mark.parametrize("label", [" yellow rust ", "YELLOW_RUST", "yellow-rust"])
def test_harmless_model_label_formatting_is_normalized(label):
    assert disease_code_for_model_label(label) == "STRIPE_RUST"


def test_unknown_model_class_is_not_silently_mapped():
    with pytest.raises(ImproperlyConfigured, match="Unconfigured disease model class"):
        disease_code_for_model_label("Bottle")


def _post_prediction(tmp_path, settings, result):
    settings.MEDIA_ROOT = tmp_path
    farmer = User.objects.create_user(email=f"mapping-{result.predicted_disease_code.lower()}@example.com", role="FARMER")
    client = APIClient(); client.force_authenticate(farmer)
    predictor = type("Predictor", (), {"model_version": "mapping-test", "predict": lambda self, image: result})()
    screening = type("Screening", (), {"screen": lambda self, image: ScreeningResult(True, wheat_validated=True)})()
    image = BytesIO(); Image.new("RGB", (32, 32), "green").save(image, "PNG")
    upload = SimpleUploadedFile("wheat.png", image.getvalue(), content_type="image/png")
    with patch("apps.disease_detection.serializers.ImageValidationService.validate", side_effect=lambda value: value), patch(
        "apps.disease_detection.services.analysis.get_prediction_service", return_value=predictor
    ), patch("apps.disease_detection.services.analysis.get_screening_provider", return_value=screening):
        return client.post("/api/disease-detection/analyze/", {"capture_source": "GALLERY", "image": upload}, format="multipart")


def test_healthy_prediction_is_successful_without_treatment(tmp_path, settings):
    response = _post_prediction(tmp_path, settings, PredictionResult(
        accepted=True, predicted_disease_code="HEALTHY", predicted_disease_name="Healthy", confidence=.95
    ))
    assert response.status_code == 201
    assert response.data["status"] == "diagnosed"
    assert response.data["diagnosis"] == {"class": "Healthy", "code": "HEALTHY", "confidence": .95}
    assert response.data["scan"]["disease"]["code"] == "HEALTHY"
    assert response.data["scan"]["recommendation"] is None


def test_successful_prediction_resolves_reference_and_recommendation(tmp_path, settings):
    response = _post_prediction(tmp_path, settings, PredictionResult(
        accepted=True, predicted_disease_code="LEAF_RUST", predicted_disease_name="Brown Rust", confidence=.95
    ))
    assert response.status_code == 201
    assert response.data["status"] == "diagnosed"
    assert response.data["diagnosis"]["class"] == "Brown Rust"
    assert response.data["scan"]["disease"]["code"] == "LEAF_RUST"
    assert response.data["scan"]["recommendation"]["management"]


def test_missing_reference_returns_safe_message_and_logs_detail(tmp_path, settings, caplog):
    Disease.objects.filter(code="LEAF_RUST").update(is_active=False)
    response = _post_prediction(tmp_path, settings, PredictionResult(
        accepted=True, predicted_disease_code="LEAF_RUST", predicted_disease_name="Brown Rust", confidence=.95
    ))
    assert response.status_code == 503
    assert response.data['status'] == 'ERROR'
    assert response.data['code'] == 'disease_configuration_error'
    assert response.data['scan']['public_id']
    assert response.data['scan']['rejection_code'] == 'ANALYSIS_FAILED'
    assert response.data['scan']['predicted_disease'] is None
    assert 'Photo saved' in response.data['message']
    assert "LEAF_RUST" in caplog.text
