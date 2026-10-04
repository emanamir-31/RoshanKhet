import importlib.util
import math
from pathlib import Path


SCRIPT = Path(__file__).resolve().parents[2] / "tools/disease_training/validate_model.py"
SPEC = importlib.util.spec_from_file_location("disease_validation", SCRIPT)
validation = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(validation)


def row(actual, predicted, top1, top2, status):
    return {
        "actual_class": actual,
        "predicted_class": predicted,
        "top1_confidence": top1,
        "top2_confidence": top2,
        "confidence_margin": top1 - top2,
        "classification_status": status,
        "prediction_correct": actual == predicted,
    }


def test_current_metrics_and_threshold_sweep_math():
    rows = [
        row("Aphid", "Aphid", 0.80, 0.10, "CLASSIFIED"),
        row("Aphid", "Blast", 0.60, 0.20, "CLASSIFIED"),
        row("Blast", "Blast", 0.45, 0.20, "UNCLASSIFIED"),
        row("Blast", "Aphid", 0.52, 0.49, "UNCLASSIFIED"),
    ]
    metrics = validation.metrics_for(rows, 0.50, 0.10)
    assert metrics["coverage"] == 0.5
    assert metrics["rejection_rate"] == 0.5
    assert metrics["accepted_accuracy"] == 0.5
    assert metrics["wrong_predictions_accepted"] == 1
    sweep = validation.threshold_sweep(rows)
    assert len(sweep) == 35


def test_per_class_statistics_include_rejections_and_accuracy():
    rows = [
        row("Aphid", "Aphid", 0.80, 0.10, "CLASSIFIED"),
        row("Aphid", "Blast", 0.40, 0.30, "UNCLASSIFIED"),
    ]
    stats = validation.class_statistics(rows, ["Aphid", "Blast"])
    aphid = stats[0]
    assert aphid["total_images"] == 2
    assert aphid["classified_images"] == 1
    assert aphid["unclassified_images"] == 1
    assert aphid["accuracy_among_classified"] == 1.0
    assert aphid["rejection_rate"] == 0.5
    assert math.isnan(stats[1]["accuracy_among_classified"])


def test_manifest_label_normalization_does_not_guess_unknown_classes():
    classes = ["Stem fly", "Yellow Rust"]
    assert validation.normalize_label("stem_fly", classes) == "Stem fly"
    assert validation.normalize_label("yellow rust", classes) == "Yellow Rust"
    try:
        validation.normalize_label("not wheat", classes)
    except ValueError as exc:
        assert "Unknown class label" in str(exc)
    else:
        raise AssertionError("Unknown labels must fail validation")
