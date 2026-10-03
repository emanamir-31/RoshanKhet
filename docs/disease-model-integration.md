# Disease model integration

RoshanKhet now uses the existing `/api/disease-detection/analyze/` endpoint for real local LiteRT inference. No parallel prediction endpoint was added.

## Deployed artifact

- Architecture: MobileNetV3Large with embedded preprocessing
- Input: RGB `224 × 224`, `float32`
- Classes: 15
- Recorded held-out Keras accuracy: `0.8091872930526733`
- Model version: `1.0.0`
- Model SHA-256: `b4ad9c4af0a5d53aea4fa2b08da623ed8138056bb628140327fcf6204e38cc1d`

The provider performs RGB conversion, bilinear resize, and `float32` conversion only. It does not divide by 255 or apply another MobileNet preprocessing function because preprocessing is embedded in the trained model.

## Production configuration

Install `backend/requirements.txt`, apply migrations, and seed the 15 supported disease references:

```powershell
python manage.py migrate --settings=config.settings.production
python manage.py seed_initial_data --settings=config.settings.production
```

Production defaults to `AI_INFERENCE_PROVIDER=tflite`. Paths can be overridden with:

```text
DISEASE_MODEL_PATH=models/disease/roshan_khet_disease_optimized.tflite
DISEASE_MODEL_MANIFEST_PATH=models/disease/deployment_manifest.json
DISEASE_DECISION_CONFIG_PATH=models/disease/disease_decision_config.json
```

Production settings reject the mock provider. Development settings default to the deterministic mock so the established test suite remains isolated; use `AI_INFERENCE_PROVIDER=tflite` locally for real-model testing.

## Runtime flow

1. Flutter selects camera/gallery image and an owned crop.
2. Flutter sends multipart `crop`, `capture_source`, and `image` fields.
3. Django validates ownership and the image.
4. A cached, thread-safe LiteRT interpreter performs inference.
5. Class-specific thresholds determine accepted or uncertain status.
6. Uncertain responses include the top three predictions.
7. The scan and decision metadata are stored in PostgreSQL.
8. Flutter renders the API response and loads history from Django.

Model predictions are decision support. The seeded recommendation catalog avoids prescribing chemical products or dosages and directs uncertain or actionable cases to qualified local agricultural guidance.

## Validation completed

- The bundled optimized model was loaded and executed through LiteRT.
- Five provider/API tests passed, covering preprocessing, decision thresholds, configuration failures, concurrent inference, multipart upload, persistence, and history.
- The complete backend suite passed with 137 tests and 4 explicitly skipped PostgreSQL-only tests.
- The complete Flutter suite passed with 25 tests, including the disease API multipart contract.
- Django's production system check passed while validating the real model, manifest, checksum, tensor shape, and class map.

Deployment acceptance still requires representative field photographs on physical Android/iOS devices and review of recommendations and model outcomes by a qualified agricultural specialist. The recorded 80.9% accuracy comes from the supplied training manifest; this integration did not independently reproduce training because the source dataset was not included.
