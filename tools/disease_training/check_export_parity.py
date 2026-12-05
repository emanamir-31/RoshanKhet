"""Compare saved Keras/LiteRT exports and notebook/production preprocessing.

Uses local photos listed in the internet smoke-test JSON; no API calls or DB writes.
TensorFlow is a development-only dependency, not a production requirement.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import logging
import os
from pathlib import Path
import sys

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "3")
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "backend"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=ROOT / "docs/disease-internet-test-2026-12-06.json")
    parser.add_argument("--output", type=Path, default=ROOT / "docs/disease-export-parity-2026-12-06.json")
    args = parser.parse_args()
    import numpy as np
    import tensorflow as tf
    import django
    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")
    django.setup()
    logging.disable(logging.CRITICAL)
    from apps.disease_detection.services.inference import get_prediction_service

    predictor = get_prediction_service()
    keras_path = ROOT / "backend/models/disease/roshan_khet_mobilenetv3.keras"
    model = tf.keras.models.load_model(keras_path, compile=False, safe_mode=True)
    samples = json.loads(args.manifest.read_text(encoding="utf-8"))["results"]
    output = dict(
        tensorflow_version=tf.__version__,
        keras_sha256=hashlib.sha256(keras_path.read_bytes()).hexdigest(),
        tflite_sha256=predictor.model_sha256,
        classes=predictor.classes,
        parity_tolerance=dict(atol=1e-4, rtol=1e-4),
        pipelines={
            "production": "Pillow EXIF transpose, RGB, bilinear resize 224x224, float32 0-255",
            "notebook": "tf.io.decode_image(channels=3, expand_animations=False), tf.image.resize([224,224]) default bilinear/no antialias, float32 0-255",
        },
        results=[],
    )

    def lite(tensor):
        with predictor._lock:
            predictor.interpreter.set_tensor(predictor.input_info["index"], tensor)
            predictor.interpreter.invoke()
            return predictor.interpreter.get_tensor(predictor.output_info["index"])[0].copy()

    def summarize(vector, expected):
        index = int(np.argmax(vector))
        return dict(label=predictor.classes[index], score=float(vector[index]),
                    correct=predictor.classes[index] == expected,
                    accepted=predictor.decide(vector).accepted,
                    probabilities=vector.tolist())

    for sample in samples:
        path = ROOT / sample["file"]
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        if digest != sample["sha256"]:
            raise ValueError(f"Photo {sample['id']} differs from smoke-test input")
        with path.open("rb") as image:
            production = predictor.prepare_image(image)
        decoded = tf.io.decode_image(tf.io.read_file(str(path)), channels=3, expand_animations=False)
        original = tf.cast(tf.image.resize(decoded, [224, 224]), tf.float32).numpy()[None, ...]
        # Explicit training=False disables saved augmentation/dropout in Keras.
        kp = model(production, training=False).numpy()[0]
        lp = lite(production)
        kn = model(original, training=False).numpy()[0]
        ln = lite(original)
        row = dict(id=sample["id"], expected=sample["expected"], photo_sha256=digest,
                   production_keras=summarize(kp, sample["expected"]),
                   production_tflite=summarize(lp, sample["expected"]),
                   notebook_keras=summarize(kn, sample["expected"]),
                   notebook_tflite=summarize(ln, sample["expected"]),
                   production_export_max_abs_diff=float(np.max(np.abs(kp-lp))),
                   notebook_export_max_abs_diff=float(np.max(np.abs(kn-ln))),
                   production_export_allclose=bool(np.allclose(kp, lp, atol=1e-4, rtol=1e-4)),
                   notebook_export_allclose=bool(np.allclose(kn, ln, atol=1e-4, rtol=1e-4)),
                   preprocessing_pixel_mean_abs_diff=float(np.mean(np.abs(production-original))),
                   preprocessing_prediction_max_abs_diff=float(np.max(np.abs(lp-ln))),
                   matches_previous_tflite_label=predictor.classes[int(np.argmax(lp))] == sample["predicted"])
        output["results"].append(row)
        print(json.dumps(dict(id=row["id"], expected=row["expected"],
                              production=row["production_tflite"]["label"],
                              notebook=row["notebook_tflite"]["label"],
                              parity_diff=row["production_export_max_abs_diff"])), flush=True)
    rows = output["results"]
    output["summary"] = dict(
        images=len(rows),
        production_export_top1_matches=sum(r["production_keras"]["label"] == r["production_tflite"]["label"] for r in rows),
        notebook_export_top1_matches=sum(r["notebook_keras"]["label"] == r["notebook_tflite"]["label"] for r in rows),
        production_export_allclose=sum(r["production_export_allclose"] for r in rows),
        notebook_export_allclose=sum(r["notebook_export_allclose"] for r in rows),
        max_export_abs_diff=max(max(r["production_export_max_abs_diff"], r["notebook_export_max_abs_diff"]) for r in rows),
        preprocessing_top1_changes=sum(r["production_tflite"]["label"] != r["notebook_tflite"]["label"] for r in rows),
        production_correct=sum(r["production_tflite"]["correct"] for r in rows),
        notebook_correct=sum(r["notebook_tflite"]["correct"] for r in rows),
        previous_labels_reproduced=sum(r["matches_previous_tflite_label"] for r in rows),
    )
    args.output.write_text(json.dumps(output, indent=2) + "\n", encoding="utf-8")
    print("SUMMARY", json.dumps(output["summary"]), flush=True)


if __name__ == "__main__":
    main()
