# Disease model training

This directory contains the reproducible local trainer supplied for RoshanKhet's 15-class MobileNetV3Large wheat model.

Use Python 3.11 or 3.12 for training:

```powershell
.\setup_windows.bat
.\.venv-ml\Scripts\python.exe train_local.py --download-kaggle --dataset-root dataset --output training_output
```

The final training run must keep near-duplicate cleaning enabled. Compare its held-out result with the currently deployed model's recorded Keras test accuracy of `0.8091872930526733`. Do not deploy a materially worse result without investigation.

Production inference does not require TensorFlow. The Django backend uses `ai-edge-litert` and the artifacts under `backend/models/disease/`.

## Validate the deployed model

Restore the original labeled test split, then run the production-path evaluator:

```powershell
python validate_model.py --test-csv training_output/splits/test.csv
```

If CSV paths are relative to another directory, add `--data-root <directory>`.
A class-folder layout is also supported with `--test-dir <directory>`. The script
uses the deployed production predictor without changing its thresholds and writes:

- `docs/disease-validation-results.csv`
- `docs/disease-threshold-analysis.csv`
- `docs/disease-validation-report.md`

Use `--allow-empty` only to create clearly marked blocked/header-only artifacts
when held-out data is unavailable; it exits with status 2 in that case.
