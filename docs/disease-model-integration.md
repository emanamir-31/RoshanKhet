# Disease model integration

The previous disease model, deployment manifest, and calibration configuration have been replaced by the supplied MobileNetV3Large candidate. The runtime reads the supplied export directly.

## Artifacts

All five supplied files are in `backend/models/disease/`:

- `roshan_khet_mobilenetv3.tflite`: runtime inference weights.
- `class_names.json`: authoritative order of the 15 output classes.
- `metadata.json`: architecture, dimensions, class count, and experimental training metrics.
- `roshan_khet_mobilenetv3.keras`: original Keras export retained for training/reference; it is not loaded by the API.
- `tflite_test_results.csv`: supplied evaluation records; it is not read during requests.

The provider validates the class list, disease reference mapping, architecture, input/output dimensions, and float32 tensor types before serving predictions. Model versions are derived from the deployed TFLite SHA-256; this candidate is `mobilenetv3-c2de49a91d8e`.

## Configuration

Install `backend/requirements.txt` and run migrations. Development and production use local LiteRT inference by default.

```text
AI_INFERENCE_PROVIDER=tflite
DISEASE_MODEL_PATH=models/disease/roshan_khet_mobilenetv3.tflite
DISEASE_CLASS_NAMES_PATH=models/disease/class_names.json
DISEASE_MODEL_METADATA_PATH=models/disease/metadata.json
DISEASE_MIN_CONFIDENCE=0.50
DISEASE_MIN_MARGIN=0.10
```

The old manifest and decision-config settings have been removed. Confidence and margin are application policies, not calibrated claims from the new export. No old per-class calibration is used.

## Request flow

The mobile client uploads an image to `/api/disease-detection/analyze/`. After wheat validation, the disease provider applies EXIF orientation, converts to RGB, resizes with bilinear interpolation to 224 by 224, and passes float32 pixels in the 0 to 255 range. Normalization is embedded in the supplied network. Its softmax output is read once, mapped in the exact exported class order, and returned with the top three alternatives.

The API stores the actual prediction, confidence, model version, and classification decision for history. Existing image quality checks, crop relevance validation, ownership, and recommendation catalog remain part of the application flow. A closed-set classifier cannot establish wheat relevance. The configured Google Gemini vision validator must return WHEAT before disease inference runs; missing credentials, unavailable validation, and ambiguous results block diagnoses. See [wheat validation setup](wheat-relevance-validator.md).

The camera/gallery flow reads the selected image as bytes and preserves the original filename through preview, upload, and results. Browser blob URLs are not treated as filesystem paths. When wheat verification is unavailable, the result screen explains that service limitation and withholds diagnoses and recommendations. Users are not asked to retake an image to resolve a missing validator. Disease severity is left blank because this model has no severity output.

## Evaluation

The supplied metadata reports experimental accuracy of 0.874818 on 1,374 images and `independent_test_benchmark=false`. This must not be described as an independent field benchmark.

Reproduce the application preprocessing and inference path with:

```powershell
.\.venv-ml\Scripts\python.exe tools/disease_training/validate_model.py --test-csv backend/models/disease/tflite_test_results.csv
```

The CSV refers to local dataset images outside the repository. Restore those images or pass an alternative labeled split when running elsewhere. Results and threshold sweeps are recorded in `docs/disease-validation-report.md` and its companion CSV files. Small differences from supplied export metrics can arise from image decoding and resize implementations.
