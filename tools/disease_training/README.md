# Disease model training

This directory contains the reproducible local trainer supplied for RoshanKhet's 15-class MobileNetV3Large wheat model.

Use Python 3.11 or 3.12 for training:

```powershell
.\setup_windows.bat
.\.venv-ml\Scripts\python.exe train_local.py --download-kaggle --dataset-root dataset --output training_output
```

The deployed candidate is the supplied MobileNetV3 export, not an output from this local trainer. Its metadata reports experimental accuracy of 0.874818 and explicitly marks the benchmark as non-independent. Future training must keep near-duplicate cleaning enabled and compare candidates on the same independent evaluation split. The trainer exports the current class_names.json / metadata.json deployment format.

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

## Check the Keras export and training preprocessing

With TensorFlow installed in the development environment and the smoke-test
photos present locally, run from the repository root:

```powershell
.\.venv-ml\Scripts\python.exe tools/disease_training/check_export_parity.py
```

This compares both exports on identical production tensors and on tensors made
with the original notebook's TensorFlow decode/resize pipeline. It disables
Keras training behavior, verifies photo hashes, and records full output vectors.
It makes no external API calls or database writes. `--manifest` and `--output`
override the input results JSON and output report JSON. The default manifest
references ignored local images downloaded for the 6 December internet test;
those images must be restored before reproducing the check on another machine.
TensorFlow remains optional for production inference.
