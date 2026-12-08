"""Unit checks for save ordering; no database or external provider is used."""
from io import BytesIO
from types import SimpleNamespace
from unittest.mock import Mock
import hashlib

import pytest
from django.core.exceptions import ImproperlyConfigured

from apps.disease_detection.services import analysis
from apps.disease_detection.services.prediction import PredictionResult
from apps.disease_detection.services.quality_validation import ScreeningResult


@pytest.fixture
def retained_upload(monkeypatch):
    snapshots = []
    records = []

    def create(**fields):
        scan = SimpleNamespace(**fields, public_id=f"scan-{len(records)}")
        def save():
            snapshots.append({key: value for key, value in vars(scan).items() if key != 'save'})
        scan.save = save
        records.append(scan)
        save()
        return scan

    monkeypatch.setattr(analysis.DiseaseScan.objects, 'create', create)
    return records, snapshots


def test_upload_is_saved_before_model_loading_and_retained_after_configuration_failure(monkeypatch, retained_upload):
    records, snapshots = retained_upload
    def unavailable():
        assert snapshots[0]['rejection_code'] == 'ANALYSIS_PROCESSING'
        assert snapshots[0]['capture_source'] == 'CAMERA'
        raise ImproperlyConfigured('Missing model')
    monkeypatch.setattr(analysis, 'get_prediction_service', unavailable)
    with pytest.raises(analysis.SavedScanAnalysisError) as error:
        analysis.analyze(farmer=object(), image=BytesIO(b'uploaded photo'), capture_source='CAMERA')
    assert error.value.scan is records[0]
    assert error.value.configuration_error
    assert snapshots[-1]['rejection_code'] == 'ANALYSIS_FAILED'
    assert snapshots[-1]['predicted_disease'] is None
    assert snapshots[-1]['image'].getvalue() == b'uploaded photo'


def test_external_verification_failure_keeps_uploaded_image(monkeypatch, retained_upload):
    records, snapshots = retained_upload
    monkeypatch.setattr(analysis, 'get_prediction_service', lambda: Mock(model_version='test'))
    screening = Mock()
    screening.screen.side_effect = RuntimeError('Provider stopped')
    monkeypatch.setattr(analysis, 'get_screening_provider', lambda: screening)
    with pytest.raises(analysis.SavedScanAnalysisError) as error:
        analysis.analyze(farmer=object(), image=BytesIO(b'photo'), capture_source='CAMERA')
    assert not error.value.configuration_error
    assert len(records) == 1
    assert snapshots[-1]['inference_status'] == 'UNCLASSIFIED'
    assert snapshots[-1]['rejection_code'] == 'ANALYSIS_FAILED'
    assert snapshots[-1]['confidence'] is None


@pytest.mark.parametrize('source', ['CAMERA', 'GALLERY'])
@pytest.mark.parametrize('verified', [True, False, None])
def test_both_sources_use_the_same_mandatory_wheat_gate(monkeypatch, retained_upload, source, verified):
    _, snapshots = retained_upload
    predictor = Mock(model_version='unchanged-weights')
    predictor.predict.return_value = PredictionResult(accepted=True, predicted_disease_code='LEAF_RUST', predicted_disease_name='Brown Rust', confidence=.9)
    monkeypatch.setattr(analysis, 'get_prediction_service', lambda: predictor)
    screening = Mock()
    screening.screen.return_value = ScreeningResult(accepted=verified is not False, wheat_validated=verified, rejection_code='NOT_WHEAT' if verified is False else '')
    monkeypatch.setattr(analysis, 'get_screening_provider', lambda: screening)
    monkeypatch.setattr(analysis, 'resolve_disease_reference', lambda *args, **kwargs: object())
    scan = analysis.analyze(farmer=object(), image=BytesIO(b'same pixels'), capture_source=source)
    assert snapshots[0]['rejection_code'] == 'ANALYSIS_PROCESSING'
    assert len(snapshots) == 2
    if verified is True:
        predictor.predict.assert_called_once()
        assert scan.predicted_disease == 'Brown Rust'
        assert scan.inference_status == 'CLASSIFIED'
    else:
        predictor.predict.assert_not_called()
        assert scan.predicted_disease is None
        assert scan.inference_status == 'UNCLASSIFIED'


def test_prediction_failure_does_not_erase_the_saved_scan(monkeypatch, retained_upload):
    _, snapshots = retained_upload
    predictor = Mock(model_version='test')
    predictor.predict.side_effect = RuntimeError('Inference stopped')
    monkeypatch.setattr(analysis, 'get_prediction_service', lambda: predictor)
    screening = Mock()
    screening.screen.return_value = ScreeningResult(True, wheat_validated=True)
    monkeypatch.setattr(analysis, 'get_screening_provider', lambda: screening)
    with pytest.raises(analysis.SavedScanAnalysisError):
        analysis.analyze(farmer=object(), image=BytesIO(b'photo'), capture_source='CAMERA')
    assert snapshots[-1]['rejection_code'] == 'ANALYSIS_FAILED'
    assert snapshots[-1]['predicted_disease'] is None


def test_error_response_includes_retained_scan_and_exact_upload_checksum(monkeypatch):
    from apps.disease_detection import views
    raw = b'camera-upload-bytes'
    image = BytesIO(raw)
    image.size = len(raw)
    image.content_type = 'image/jpeg'
    scan = SimpleNamespace(public_id='retained-camera', rejection_reason='Photo saved.')
    error = analysis.SavedScanAnalysisError(scan, configuration_error=True)
    monkeypatch.setattr(views, 'analyze', Mock(side_effect=error))
    view = views.AnalyzeView()
    incoming = Mock()
    incoming.validated_data = {'image': image, 'capture_source': 'CAMERA'}
    outgoing = Mock(data={'public_id': 'retained-camera', 'rejection_code': 'ANALYSIS_FAILED'})
    view.get_serializer = Mock(side_effect=[incoming, outgoing])
    result = view.create(SimpleNamespace(data={}, user=object()))
    assert result.status_code == 503
    assert result.data['scan']['public_id'] == 'retained-camera'
    assert result.data['diagnosis'] is None
    assert result.data['upload_sha256'] == hashlib.sha256(raw).hexdigest()
