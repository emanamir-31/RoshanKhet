from django.conf import settings
from django.core.checks import Error, register
from django.db import connection
from django.db.migrations.recorder import MigrationRecorder

from apps.recommendations.disease_catalog import MODEL_DISEASE_CODES
from .services.class_mapping import normalize_identifier


@register()
def disease_model_check(app_configs, **kwargs):
    if getattr(settings, "AI_INFERENCE_PROVIDER", "").lower() not in {"tflite", "mobilenetv3"}:
        return []
    try:
        from .services.inference import _tflite_predictor

        _tflite_predictor()
    except Exception as exc:
        return [Error(str(exc), id="disease_detection.E001")]
    return []


@register()
def disease_reference_check(app_configs, **kwargs):
    table = "recommendations_disease"
    if table not in connection.introspection.table_names():
        return []
    if not MigrationRecorder(connection).migration_qs.filter(
        app="recommendations", name="0005_seed_deployed_model_diseases"
    ).exists():
        return []
    from apps.recommendations.models import Disease

    configured = {
        normalize_identifier(code)
        for code in Disease.objects.filter(is_active=True).values_list("code", flat=True)
    }
    missing = sorted(code for code in MODEL_DISEASE_CODES if normalize_identifier(code) not in configured)
    if missing:
        return [Error(
            "Active disease reference records are missing for: " + ", ".join(missing),
            hint="Run python manage.py migrate (or seed_initial_data for local repair).",
            id="disease_detection.E002",
        )]
    return []
