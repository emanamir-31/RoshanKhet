from __future__ import annotations

import hashlib
import json
import logging
from pathlib import Path
from threading import Lock

import numpy as np
from django.core.exceptions import ImproperlyConfigured
from PIL import Image, ImageOps

from .prediction import PredictionResult
from .class_mapping import CLASS_CODES, disease_code_for_model_label

logger = logging.getLogger(__name__)


class TFLiteDiseasePredictor:
    """Thread-safe MobileNetV3 LiteRT provider for the trained wheat model."""

    def __init__(self, model_path, manifest_path, decision_config_path, *, min_confidence=None, min_margin=None):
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
        if len(self.classes) != int(self.manifest.get("num_classes", -1)) or len(set(self.classes)) != len(self.classes):
            raise ImproperlyConfigured("Disease model manifest has an invalid class list.")
        self.min_confidence = float(
            self.decision.get("min_confidence", 0.50) if min_confidence is None else min_confidence
        )
        self.min_margin = float(
            self.decision.get("min_margin", 0.10) if min_margin is None else min_margin
        )
        if not 0.0 <= self.min_confidence <= 1.0 or not 0.0 <= self.min_margin <= 1.0:
            raise ImproperlyConfigured("Disease decision thresholds must be between 0 and 1.")
        for model_class in self.classes:
            disease_code_for_model_label(model_class)
        expected_hash = self.manifest.get("sha256")
        if expected_hash:
            actual_hash = hashlib.sha256(self.model_path.read_bytes()).hexdigest()
            if actual_hash.lower() != expected_hash.lower():
                raise ImproperlyConfigured("Disease model checksum does not match deployment_manifest.json.")
        self.interpreter = Interpreter(model_path=str(self.model_path))
        self.interpreter.allocate_tensors()
        self.input_info = self.interpreter.get_input_details()[0]
        self.output_info = self.interpreter.get_output_details()[0]
        expected_input_shape = [
            1,
            int(self.manifest["input_height"]),
            int(self.manifest["input_width"]),
            int(self.manifest["input_channels"]),
        ]
        if list(map(int, self.input_info["shape"])) != expected_input_shape:
            raise ImproperlyConfigured(f"Unexpected disease model input shape: {self.input_info['shape']}")
        if self.input_info["dtype"] != np.float32:
            raise ImproperlyConfigured(f"Unexpected disease model input dtype: {self.input_info['dtype']}")
        if list(map(int, self.output_info["shape"])) != [1, len(self.classes)]:
            raise ImproperlyConfigured(f"Unexpected disease model output shape: {self.output_info['shape']}")
        if self.output_info["dtype"] != np.float32:
            raise ImproperlyConfigured(f"Unexpected disease model output dtype: {self.output_info['dtype']}")
        if tuple(self.input_info.get("quantization", (0.0, 0))) != (0.0, 0):
            raise ImproperlyConfigured("The float32 disease model unexpectedly declares quantized input parameters.")
        if tuple(self.output_info.get("quantization", (0.0, 0))) != (0.0, 0):
            raise ImproperlyConfigured("The float32 disease model unexpectedly declares quantized output parameters.")
        self._lock = Lock()
        self.model_version = self.manifest.get("model_version", "unknown")
        logger.info(
            "disease_model_loaded path=%s bytes=%s manifest=%s classes=%s version=%s min_confidence=%.3f min_margin=%.3f",
            self.model_path.resolve(), self.model_path.stat().st_size,
            self.manifest_path.resolve(), len(self.classes), self.model_version,
            self.min_confidence, self.min_margin,
        )

    def prepare_image(self, image):
        """RGB + resize + float32 only; MobileNetV3 preprocessing is embedded."""
        position = image.tell() if hasattr(image, "tell") else None
        try:
            if hasattr(image, "seek"):
                image.seek(0)
            with Image.open(image) as opened:
                rgb = ImageOps.exif_transpose(opened).convert("RGB").resize((224, 224), Image.Resampling.BILINEAR)
                sample = np.asarray(rgb, dtype=np.float32)
        finally:
            if position is not None and hasattr(image, "seek"):
                image.seek(position)
        tensor = np.expand_dims(sample, axis=0)
        logger.info(
            "disease_preprocessing expected_shape=%s actual_shape=%s dtype=%s min=%.3f max=%.3f mean=%.3f rgb=true embedded_preprocessing=true",
            tuple(map(int, self.input_info["shape"])), tensor.shape, tensor.dtype,
            float(tensor.min()), float(tensor.max()), float(tensor.mean()),
        )
        return tensor

    def decide(self, probabilities):
        probabilities = np.asarray(probabilities, dtype=np.float32)
        if probabilities.shape != (len(self.classes),) or not np.all(np.isfinite(probabilities)):
            raise ImproperlyConfigured("Disease model returned an invalid output vector.")
        # The exported model's final activation is softmax. Enforce that
        # contract rather than applying softmax a second time.
        if probabilities.min() < -1e-5 or probabilities.max() > 1.00001 or not np.isclose(probabilities.sum(), 1.0, atol=1e-3):
            raise ImproperlyConfigured("Disease model output is not a probability vector as declared by the deployment artifact.")
        predicted_index = int(np.argmax(probabilities))
        predicted_name = self.classes[predicted_index]
        confidence = float(probabilities[predicted_index])
        top_indexes = np.argsort(probabilities)[-3:][::-1]
        debug_indexes = np.argsort(probabilities)[-5:][::-1]
        top2_confidence = float(probabilities[top_indexes[1]])
        margin = confidence - top2_confidence
        logger.info(
            "disease_model_diagnostics input_shape=%s output_shape=%s raw_output=%s final_probabilities=%s output_sum=%.8f "
            "top5=%s top1=%.8f top2=%.8f margin=%.8f predicted_index=%s mapped_class=%s",
            tuple(map(int, self.input_info["shape"])), tuple(map(int, self.output_info["shape"])),
            probabilities.tolist(), probabilities.tolist(), float(probabilities.sum()),
            [{"index": int(index), "label": self.classes[int(index)], "probability": float(probabilities[index])} for index in debug_indexes],
            confidence, top2_confidence, margin, predicted_index, predicted_name,
        )
        alternatives = tuple({"name": self.classes[int(index)], "code": disease_code_for_model_label(self.classes[int(index)]), "confidence": float(probabilities[index])} for index in top_indexes)
        accepted = confidence >= self.min_confidence and margin >= self.min_margin
        if confidence < self.min_confidence:
            reason = "The model confidence is too low to classify this image reliably."
        elif margin < self.min_margin:
            reason = "The leading disease possibilities are too close to classify this image reliably."
        else:
            reason = ""
        return PredictionResult(
            accepted=accepted,
            predicted_disease_code=disease_code_for_model_label(predicted_name),
            predicted_disease_name=predicted_name,
            confidence=confidence,
            severity="LOW" if predicted_name == "Healthy" else "MODERATE",
            rejection_code="" if accepted else "LOW_CONFIDENCE",
            rejection_reason=reason,
            decision_threshold=self.min_confidence,
            alternatives=alternatives,
        )

    def predict(self, image):
        sample = self.prepare_image(image)
        with self._lock:
            self.interpreter.set_tensor(self.input_info["index"], sample)
            self.interpreter.invoke()
            probabilities = self.interpreter.get_tensor(self.output_info["index"])[0].copy()
        return self.decide(probabilities)
