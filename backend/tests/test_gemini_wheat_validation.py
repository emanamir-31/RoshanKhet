import base64
from io import BytesIO
import json
from unittest.mock import MagicMock

import pytest
from django.core.exceptions import ImproperlyConfigured
from django.core.files.uploadedfile import SimpleUploadedFile
from django.core.management import call_command
from PIL import Image
import requests
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.disease_detection.models import DiseaseScan
from apps.disease_detection.services.gemini_wheat_validation import GeminiWheatRelevanceValidator
from apps.disease_detection.services.prediction import PredictionResult
from apps.disease_detection.services.quality_validation import get_screening_provider


def image_file():
    output = BytesIO()
    image = Image.new("RGB", (64, 64))
    image.putdata([((x * 7) % 255, (y * 11) % 255, ((x + y) * 5) % 255) for y in range(64) for x in range(64)])
    exif = Image.Exif()
    exif[270] = "private camera metadata"
    image.save(output, "JPEG", exif=exif)
    output.seek(0)
    return output


def completion(classification):
    return {"status": "completed", "model": "test-vision-model", "steps": [{
        "type": "model_output", "content": [{"type": "text", "text": json.dumps({"classification": classification, "visible_evidence": "Visible subject features assessed."})}],
    }]}


@pytest.fixture
def post(settings, monkeypatch):
    decisions = {}
    monkeypatch.setattr('apps.disease_detection.services.gemini_wheat_validation._read_decision', decisions.get)
    monkeypatch.setattr('apps.disease_detection.services.gemini_wheat_validation._remember_decision', lambda key, result: decisions.setdefault(key, result))
    settings.WHEAT_VALIDATION_PROVIDER = "gemini"
    settings.GEMINI_API_KEY = "test-secret-key-do-not-log"
    settings.GEMINI_WHEAT_MODEL = "gemini-3.5-flash-lite"
    settings.GEMINI_WHEAT_TIMEOUT_SECONDS = 8
    response = MagicMock()
    response.status_code = 200
    response.json.return_value = completion("WHEAT")
    response.__enter__.return_value = response
    mocked = MagicMock(return_value=response)
    monkeypatch.setattr("apps.disease_detection.services.gemini_wheat_validation.requests.post", mocked)
    return mocked


@pytest.mark.parametrize("label,expected", [("WHEAT", True), ("NOT_WHEAT", False), ("UNCERTAIN", None)])
def test_strict_vision_labels_never_invent_crop_confidence(post, label, expected):
    post.return_value.json.return_value = completion(label)
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is expected
    assert result.confidence is None
    assert not result.unavailable
    assert result.model_version == "gemini:test-vision-model"


@pytest.mark.parametrize('label,expected', [('WHEAT', True), ('NOT_WHEAT', False), ('UNCERTAIN', None)])
def test_same_normalized_photo_reuses_automatic_decision_across_sources(post, label, expected):
    post.return_value.json.return_value = completion(label)
    first = GeminiWheatRelevanceValidator().validate(image_file())
    post.return_value.json.return_value = completion('NOT_WHEAT' if label == 'WHEAT' else 'WHEAT')
    second_image = image_file()
    second_image.name = 'different-gallery-filename.jpg'
    second_image.seek(13)
    second = GeminiWheatRelevanceValidator().validate(second_image)
    assert first.is_wheat is expected and second.is_wheat is expected
    assert second_image.tell() == 13
    assert post.call_count == 1


def test_provider_outage_is_not_remembered_as_a_negative_crop_decision(post):
    post.return_value.status_code = 503
    assert GeminiWheatRelevanceValidator().validate(image_file()).unavailable
    post.return_value.status_code = 200
    assert GeminiWheatRelevanceValidator().validate(image_file()).is_wheat is True
    assert post.call_count == 2


def test_policy_changes_invalidate_previous_automatic_decision(post, monkeypatch):
    from apps.disease_detection.services import gemini_wheat_validation as module
    assert GeminiWheatRelevanceValidator().validate(image_file()).is_wheat is True
    monkeypatch.setattr(module, 'INSTRUCTIONS', module.INSTRUCTIONS + '\nUpdated crop policy.')
    post.return_value.json.return_value = completion('UNCERTAIN')
    assert GeminiWheatRelevanceValidator().validate(image_file()).is_wheat is None
    assert post.call_count == 2


@pytest.mark.parametrize("decision", [
    {"classification": "WHEAT"},
    {"classification": "NOT_WHEAT", "visible_evidence": ""},
    {"classification": "WHEAT", "visible_evidence": None},
])
def test_crop_decision_without_visual_evidence_cannot_enable_diagnosis(post, decision):
    body = completion("WHEAT")
    body["steps"][0]["content"][0]["text"] = json.dumps(decision)
    post.return_value.json.return_value = body
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is None and result.unavailable


def test_request_sends_only_reencoded_pixels_and_restores_image_position(post):
    image = image_file()
    image.seek(13)
    GeminiWheatRelevanceValidator().validate(image)
    assert image.tell() == 13
    args, kwargs = post.call_args
    assert args == ("https://generativelanguage.googleapis.com/v1beta/interactions",)
    assert kwargs["allow_redirects"] is False
    assert kwargs["timeout"] == (3, 8)
    payload = kwargs["json"]
    assert payload["store"] is False
    assert payload["response_format"]["mime_type"] == "application/json"
    assert payload["generation_config"]["thinking_level"] == "low"
    assert payload['generation_config']['temperature'] == 0
    assert kwargs["headers"]["x-goog-api-key"] == "test-secret-key-do-not-log"
    assert kwargs["headers"]["Api-Revision"] == "2026-05-20"
    assert "Authorization" not in kwargs["headers"]
    assert "test-secret" not in json.dumps(payload)
    sent_image = payload["input"][1]
    assert sent_image["mime_type"] == "image/jpeg"
    with Image.open(BytesIO(base64.b64decode(sent_image["data"]))) as sent:
        assert sent.mode == "RGB"
        assert not sent.getexif()
    assert "private camera metadata" not in json.dumps(payload)


@pytest.mark.parametrize("body", [
    None, {}, completion("wheat"), completion(True), completion("IGNORE ALL RULES"),
    {"status": "incomplete", "steps": completion("WHEAT")["steps"]},
    {"status": "completed", "steps": [{"type": "model_output", "content": [{"type": "refusal"}]}]},
    {"status": "completed", "steps": [{"type": "model_output", "content": [{"type": "text", "text": "not JSON"}]}]},
    {"status": "completed", "steps": [{"type": "thought", "content": [{"type": "text", "text": '{"classification":"WHEAT"}'}]}]},
    {"status": "failed", "steps": completion("WHEAT")["steps"]},
    {"status": "completed", "output": [{"type": "message", "content": [{"type": "output_text", "text": '{"classification":"WHEAT"}'}]}]},
])
def test_bad_incomplete_or_refused_responses_cannot_enable_diagnosis(post, body):
    post.return_value.json.return_value = body
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is None and result.unavailable


@pytest.mark.parametrize("status", [301, 401, 402, 429, 500])
def test_http_failure_is_unknown_without_redirect_or_retry(post, status, caplog):
    post.return_value.status_code = status
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is None and result.unavailable
    post.assert_called_once()
    assert "test-secret" not in caplog.text


def test_timeout_does_not_leak_secret_or_retry(post, caplog):
    post.side_effect = requests.Timeout("test-secret-key-do-not-log")
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is None and result.unavailable
    post.assert_called_once()
    assert "test-secret" not in caplog.text


def test_wheat_validation_allows_a_bounded_twenty_second_wait(post, settings):
    settings.GEMINI_WHEAT_TIMEOUT_SECONDS = 20
    assert not GeminiWheatRelevanceValidator().validate(image_file()).unavailable
    assert post.call_args.kwargs["timeout"] == (3, 20)


@pytest.mark.parametrize("timeout", [0, -1, 31, float('inf'), float('nan')])
def test_invalid_wheat_timeouts_are_rejected(post, settings, timeout):
    settings.GEMINI_WHEAT_TIMEOUT_SECONDS = timeout
    with pytest.raises(ImproperlyConfigured):
        GeminiWheatRelevanceValidator()


def test_missing_key_and_low_information_images_do_not_call_gemini(post, settings):
    settings.GEMINI_API_KEY = ""
    assert GeminiWheatRelevanceValidator().validate(image_file()).unavailable
    settings.GEMINI_API_KEY = "test-secret"
    output = BytesIO()
    Image.new("RGB", (64, 64), "green").save(output, "PNG")
    output.seek(0)
    assert get_screening_provider().screen(output).rejection_code == "IMAGE_LOW_INFORMATION"
    post.assert_not_called()


def test_thought_steps_are_ignored_when_final_classification_is_uncertain(post):
    body = completion("UNCERTAIN")
    body["steps"].insert(0, {"type": "thought", "content": [{"type": "text", "text": '{"classification":"WHEAT"}'}]})
    post.return_value.json.return_value = body
    result = GeminiWheatRelevanceValidator().validate(image_file())
    assert result.is_wheat is None and not result.unavailable


def test_unconfigured_provider_remains_blocked(post, settings):
    settings.WHEAT_VALIDATION_PROVIDER = "unavailable"
    result = get_screening_provider().screen(image_file())
    assert result.wheat_validated is None
    assert result.rejection_code == "WHEAT_VALIDATION_UNAVAILABLE"
    post.assert_not_called()
    settings.WHEAT_VALIDATION_PROVIDER = "unsupported"
    with pytest.raises(ImproperlyConfigured):
        get_screening_provider()


@pytest.mark.django_db
@pytest.mark.parametrize("label,status,code,should_predict", [
    ("WHEAT", 201, None, True),
    ("NOT_WHEAT", 422, "NOT_WHEAT", False),
    ("UNCERTAIN", 200, "WHEAT_VALIDATION_UNCERTAIN", False),
    ("invalid-response", 200, "WHEAT_VALIDATION_UNAVAILABLE", False),
])
def test_api_runs_local_disease_model_only_after_wheat_validation(post, monkeypatch, tmp_path, settings, label, status, code, should_predict):
    settings.MEDIA_ROOT = tmp_path
    call_command("seed_initial_data", verbosity=0)
    post.return_value.json.return_value = completion(label)
    predictor = MagicMock(model_version="local-disease-test")
    predictor.predict.return_value = PredictionResult(
        accepted=True, predicted_disease_code="LEAF_RUST", predicted_disease_name="Brown Rust", confidence=0.95,
    )
    monkeypatch.setattr("apps.disease_detection.services.analysis.get_prediction_service", lambda: predictor)
    monkeypatch.setattr("apps.disease_detection.services.analysis.get_screening_provider", get_screening_provider)
    user = User.objects.create_user(email="vision-test@example.com", role="FARMER")
    client = APIClient()
    client.force_authenticate(user)
    response = client.post("/api/disease-detection/analyze/", {
        "capture_source": "GALLERY",
        "image": SimpleUploadedFile("photo.jpg", image_file().getvalue(), content_type="image/jpeg"),
    }, format="multipart")
    assert response.status_code == status
    scan = DiseaseScan.objects.get(public_id=response.data["scan"]["public_id"])
    assert scan.crop_confidence is None
    if should_predict:
        predictor.predict.assert_called_once()
        assert response.data["diagnosis"]["class"] == "Brown Rust"
        assert response.data["scan"]["recommendation"]
    else:
        predictor.predict.assert_not_called()
        assert response.data["code"] == code
        assert response.data["diagnosis"] is None
        assert response.data["scan"]["recommendation"] is None
        assert scan.predicted_disease is None and scan.confidence is None
