from django.conf import settings
from django.core.checks import Error, register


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
