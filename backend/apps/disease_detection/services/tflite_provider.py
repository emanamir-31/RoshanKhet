from __future__ import annotations

import hashlib
import json
from pathlib import Path
from threading import Lock

import numpy as np
from django.core.exceptions import ImproperlyConfigured
from PIL import Image

from .prediction import PredictionResult


CLASS_CODES = {
    "Aphid": "APHID", "Black Rust": "STEM_RUST", "Blast": "BLAST",
    "Brown Rust": "LEAF_RUST", "Common Root Rot": "COMMON_ROOT_ROT",
    "Fusarium Head Blight": "FUSARIUM_HEAD_BLIGHT", "Healthy": "HEALTHY",
    "Leaf Blight": "LEAF_BLIGHT", "Mildew": "MILDEW", "Mite": "MITE",
    "Septoria": "SEPTORIA", "Smut": "SMUT", "Stem fly": "STEM_FLY",
    "Tan spot": "TAN_SPOT", "Yellow Rust": "STRIPE_RUST",
}


class TFLiteDiseasePredictor:
    """Thread-safe MobileNetV3 LiteRT provider for the trained wheat model."""

    def __init__(self, model_path, manifest_path, decision_config_path):
        try:
            from ai_edge_litert.interpreter import Interpreter
        except ImportError as exc:
            raise ImproperlyConfigured("ai-edge-litert is required for TFLite disease inference.") from exc
        self.model_path = Path(model_path)
        self.manifest_path = Path(manifest_path)
        self.decision_config_path = Path(decision_config_path)
        for path in (self.model_path, self.manifest_path, self.decision_config_path):
            if not path.is_file():
                raise ImproperlyConfigured(f"Disease model artifact is missing: {path}")
        self.manifest = json.loads(self.manifest_path.read_text(encoding="utf-8"))
        self.decision = json.loads(self.decision_config_path.read_text(encoding="utf-8"))
        self.classes = list(self.manifest["classes"])
        self.thresholds = self.decision["class_thresholds"]
        if set(self.classes) != set(CLASS_CODES):
            raise ImproperlyConfigured("Disease model classes do not match the supported class-code mapping.")
        expected_hash = self.manifest.get("sha256")
        if expected_hash:
            actual_hash = hashlib.sha256(self.model_path.read_bytes()).hexdigest()
            if actual_hash.lower() != expected_hash.lower():
                raise ImproperlyConfigured("Disease model checksum does not match deployment_manifest.json.")
        self.interpreter = Interpreter(model_path=str(self.model_path))
        self.interpreter.allocate_tensors()
        self.input_info = self.interpreter.get_input_details()[0]
        self.output_info = self.interpreter.get_output_details()[0]
        if list(map(int, self.input_info["shape"])) != [1, 224, 224, 3]:
            raise ImproperlyConfigured(f"Unexpected disease model input shape: {self.input_info['shape']}")
        if self.input_info["dtype"] != np.float32:
            raise ImproperlyConfigured(f"Unexpected disease model input dtype: {self.input_info['dtype']}")
        if list(map(int, self.output_info["shape"])) != [1, len(self.classes)]:
            raise ImproperlyConfigured(f"Unexpected disease model output shape: {self.output_info['shape']}")
        self._lock = Lock()
        self.model_version = self.manifest.get("model_version", "unknown")

    def prepare_image(self, image):
        """RGB + resize + float32 only; MobileNetV3 preprocessing is embedded."""
        position = image.tell() if hasattr(image, "tell") else None
        try:
            if hasattr(image, "seek"):
                image.seek(0)
            with Image.open(image) as opened:
                rgb = opened.convert("RGB").resize((224, 224), Image.Resampling.BILINEAR)
                sample = np.asarray(rgb, dtype=np.float32)
        finally:
            if position is not None and hasattr(image, "seek"):
                image.seek(position)
        return np.expand_dims(sample, axis=0)

    def decide(self, probabilities):
        probabilities = np.asarray(probabilities, dtype=np.float32)
        predicted_index = int(np.argmax(probabilities))
        predicted_name = self.classes[predicted_index]
        confidence = float(probabilities[predicted_index])
        threshold = self.thresholds.get(predicted_name)
        top_indexes = np.argsort(probabilities)[-3:][::-1]
        alternatives = tuple({"name": self.classes[int(index)], "code": CLASS_CODES[self.classes[int(index)]], "confidence": float(probabilities[index])} for index in top_indexes)
        accepted = threshold is not None and confidence >= float(threshold)
        reason = "" if accepted else ("This class requires expert confirmation." if threshold is None else "Confidence is below the validated class threshold.")
        return PredictionResult(
            accepted=accepted,
            predicted_disease_code=CLASS_CODES[predicted_name],
            predicted_disease_name=predicted_name,
            confidence=confidence,
            severity="LOW" if predicted_name == "Healthy" else "MODERATE",
            rejection_code="" if accepted else "LOW_CONFIDENCE",
            rejection_reason=reason,
            decision_threshold=None if threshold is None else float(threshold),
            alternatives=alternatives,
        )

    def predict(self, image):
        sample = self.prepare_image(image)
        with self._lock:
            self.interpreter.set_tensor(self.input_info["index"], sample)
            self.interpreter.invoke()
            probabilities = self.interpreter.get_tensor(self.output_info["index"])[0].copy()
        return self.decide(probabilities)
