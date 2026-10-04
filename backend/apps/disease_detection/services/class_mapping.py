import re
import logging

from django.core.exceptions import ImproperlyConfigured

logger = logging.getLogger(__name__)


def normalize_identifier(value):
    """Normalize harmless presentation differences without guessing synonyms."""
    return re.sub(r"[^a-z0-9]+", "_", str(value).strip().casefold()).strip("_")


_MODEL_LABEL_CODES = {
    "Aphid": "APHID",
    "Black Rust": "STEM_RUST",
    "Blast": "BLAST",
    "Brown Rust": "LEAF_RUST",
    "Common Root Rot": "COMMON_ROOT_ROT",
    "Fusarium Head Blight": "FUSARIUM_HEAD_BLIGHT",
    "Healthy": "HEALTHY",
    "Leaf Blight": "LEAF_BLIGHT",
    "Mildew": "MILDEW",
    "Mite": "MITE",
    "Septoria": "SEPTORIA",
    "Smut": "SMUT",
    "Stem fly": "STEM_FLY",
    "Tan spot": "TAN_SPOT",
    "Yellow Rust": "STRIPE_RUST",
}

CLASS_CODES = dict(_MODEL_LABEL_CODES)
_NORMALIZED_MODEL_LABEL_CODES = {
    normalize_identifier(label): code for label, code in _MODEL_LABEL_CODES.items()
}


def disease_code_for_model_label(label):
    try:
        return _NORMALIZED_MODEL_LABEL_CODES[normalize_identifier(label)]
    except KeyError as exc:
        raise ImproperlyConfigured(
            f"Unconfigured disease model class label: {label!r}."
        ) from exc


def resolve_disease_reference(code, *, crop_type=None):
    from apps.recommendations.models import Disease

    normalized_code = normalize_identifier(code)
    logger.info("disease_reference_lookup code=%s normalized=%s crop_type=%s", code, normalized_code, crop_type)
    matches = [
        disease
        for disease in Disease.objects.filter(is_active=True)
        if normalize_identifier(disease.code) == normalized_code
    ]
    if not matches:
        raise ImproperlyConfigured(
            f"No active disease reference record exists for canonical code {code!r}."
        )
    if len(matches) > 1:
        raise ImproperlyConfigured(
            f"Multiple active disease reference records resolve to canonical code {code!r}."
        )
    disease = matches[0]
    if crop_type and normalize_identifier(disease.crop_type) != normalize_identifier(crop_type):
        raise ImproperlyConfigured(
            f"Disease reference {code!r} is configured for {disease.crop_type!r}, not {crop_type!r}."
        )
    logger.info(
        "disease_reference_found code=%s disease_id=%s slug=%s recommendation=%s",
        code, disease.pk, disease.slug, hasattr(disease, "recommendation"),
    )
    return disease
