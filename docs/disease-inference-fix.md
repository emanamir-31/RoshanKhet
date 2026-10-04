# Disease inference classification fix

**Date:** 4 October 2026

## Outcome

The inference pipeline now treats classification, uncertainty, and execution failure as separate outcomes:

- `CLASSIFIED`: confidence is at least 0.50 and the top-1/top-2 margin is at least 0.10.
- `UNCLASSIFIED`: either signal is below its configured minimum.
- `ERROR`: model/configuration execution failed; returned with HTTP 503.

The backend is the decision authority. Flutter displays the backend status and does not apply a confidence threshold.

## Investigation findings

| Check | Finding |
|---|---|
| Training image size | 224 × 224 × 3 |
| Training channel order | RGB |
| Training resize | TensorFlow bilinear resize |
| Training dtype/range | `float32`, pixel range 0–255 |
| Training normalization | No external division by 255 or `preprocess_input` |
| Embedded preprocessing | Yes, `MobileNetV3Large(include_preprocessing=True)` |
| Previous inference | EXIF correction, RGB conversion, Pillow bilinear resize to 224 × 224, `float32`, range 0–255 |
| Double normalization | No |
| RGB/BGR mismatch | No |
| Model input | `[1, 224, 224, 3]`, `float32` |
| Model output | `[1, 15]`, softmax probabilities |
| Output sum | Approximately 1.0; no second softmax is applied |
| Class order | Read from the deployment manifest; matches the sorted training mapping |

Pillow and TensorFlow both use bilinear resizing here, although their implementations are not promised to be bit-identical. The material rejection defect was the decision layer: old per-class thresholds ranged from 0.70 to 0.99, and `Black Rust`, `Leaf Blight`, and `Tan spot` had `null` thresholds that made them impossible to accept regardless of confidence.

## Authoritative class order

0. Aphid
1. Black Rust
2. Blast
3. Brown Rust
4. Common Root Rot
5. Fusarium Head Blight
6. Healthy
7. Leaf Blight
8. Mildew
9. Mite
10. Septoria
11. Smut
12. Stem fly
13. Tan spot
14. Yellow Rust

The backend reads this order from `deployment_manifest.json`; it does not construct or guess the order at runtime. Every label is also checked against the canonical disease-code mapping at provider startup.

## New decision settings

- `DISEASE_MIN_CONFIDENCE=0.50`
- `DISEASE_MIN_MARGIN=0.10`

Both are environment-configurable and validated to remain in the range 0–1. These are conservative starting values, not claimed scientific calibration. They should later be tuned against a preserved validation set and labeled phone images.

## Diagnostics

Development/server logs now record the expected/actual tensor shape, dtype, input min/max, full 15-value raw output, output sum, top five mapped classes, top-1, top-2, margin, predicted index, and mapped label. No image bytes, filename, image hash, or user identifier is included in these model diagnostic events.

## Real model checks available in this repository

| Image | Expected | Predicted | Top 1 | Top 2 | Margin | Status |
|---|---|---|---:|---:|---:|---|
| `forum-wheat-leaf.jpg` | Blast (existing regression assertion) | Blast | 0.910253 | 0.037769 Aphid | 0.872485 | CLASSIFIED |
| `scan-wheat-leaf.jpg` | No independent label stored | Blast | 0.659643 | 0.173535 Tan spot | 0.486109 | CLASSIFIED |

The second image proves that a clear 0.66 prediction is no longer rejected only because it is below 0.70.

The repository does **not** contain labeled Yellow Rust, Brown Rust, Mildew, Healthy, or other validation images. Consequently, multi-class image accuracy has not been claimed. Those checks require the original cleaned test split or separately supplied labeled field images.

## Decision boundary tests

The requested probability examples are covered directly:

- 0.82 vs 0.08 → CLASSIFIED
- 0.64 vs 0.18 → CLASSIFIED
- 0.56 vs 0.20 → CLASSIFIED
- 0.52 vs 0.49 → UNCLASSIFIED (normalized because the rounded pair totals 1.01)
- 0.31 vs 0.27 → UNCLASSIFIED

## Flutter review

No Flutter confidence cutoff was present. The result screen previously combined lowercase API status with stored inference state. It now obeys only the backend response status `CLASSIFIED` or `UNCLASSIFIED`; confidence remains display-only.

## Files changed

- `backend/config/settings/base.py`
- `backend/.env.example`
- `backend/models/disease/disease_decision_config.json`
- `backend/apps/disease_detection/models.py`
- `backend/apps/disease_detection/migrations/0006_classification_statuses.py`
- `backend/apps/disease_detection/services/analysis.py`
- `backend/apps/disease_detection/services/inference.py`
- `backend/apps/disease_detection/services/prediction.py`
- `backend/apps/disease_detection/services/tflite_provider.py`
- `backend/apps/disease_detection/views.py`
- `backend/tests/test_tflite_disease_provider.py`
- `backend/tests/test_disease_class_mapping.py`
- `mobile/lib/Features/DiseaseDetection/DiagnosisResultScreen.dart`
- disease-related Flutter tests

## Remaining validation requirement

Before production calibration, restore the original labeled test split or supply representative labeled phone images for at least Yellow Rust, Brown Rust, Mildew, Healthy, and several additional classes. Record top-1, top-2, margin, and status for each. The present fix establishes correct preprocessing/output handling and removes the over-aggressive rule, but it does not manufacture evidence that is absent from the repository.
