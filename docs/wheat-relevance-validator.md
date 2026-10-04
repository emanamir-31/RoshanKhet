# Wheat relevance validator contract

Roshan Khet currently has no trained wheat/non-wheat model artifact. The
production fallback therefore returns an **unknown** relevance result. Unknown
is never treated as wheat and cannot produce a confirmed disease diagnosis.
The existing 15-class model still runs for diagnostic evidence, but its result
is returned as `uncertain` until wheat relevance can be established by a real
validator.

The plug-in boundary is `WheatRelevanceValidator` in
`backend/apps/disease_detection/services/quality_validation.py`.

## Required future artifact

- Task: binary image classification (`WHEAT`, `NOT_WHEAT`)
- Intended input: one RGB image; orientation must be normalized before resize
- Input size, dtype, range, resize/crop policy, and normalization: must be
  declared by the artifact's deployment manifest and implemented exactly
- Output: either a two-class probability vector with declared class order or a
  single declared wheat probability
- Output activation and quantization parameters: must be declared
- Required metadata: model version, SHA-256 checksum, class order, preprocessing
  contract, validation metrics, and a calibrated acceptance policy

Do not assume that this future model uses the disease model's 224x224,
float32/0-255 preprocessing. Its own training/export evidence is authoritative.

## Required data and evaluation

The negative class must include diverse indoor scenes, laptops, furniture,
people, hands, vehicles, buildings, animals, bare soil, screenshots, other
plants and crops, trees, grass, flowers, unrelated leaves, and random objects.
The positive class must cover wheat growth stages, plant parts, cultivars,
lighting, field backgrounds, cameras, and healthy/diseased examples.

Use subject/source-aware train/validation/test splits to prevent near-duplicate
leakage. Before integration, report per-class precision, recall, F1, confusion
matrix, false-wheat rate, false-not-wheat rate, confidence calibration, and
performance on separately collected phone images. A small hand-picked folder
of repository assets is not a valid training or validation set.

## Runtime states

- Explicit `WHEAT`: continue to the 15-class disease classifier.
- Explicit `NOT_WHEAT`: return `invalid_image`; do not run disease inference.
- Validator unavailable/unknown: disease output may be retained only as debug
  evidence; return `uncertain` with `diagnosis: null`.

