# Disease model training

This directory contains the reproducible local trainer supplied for RoshanKhet's 15-class MobileNetV3Large wheat model.

Use Python 3.11 or 3.12 for training:

```powershell
.\setup_windows.bat
.\.venv-ml\Scripts\python.exe train_local.py --download-kaggle --dataset-root dataset --output training_output
```

The final training run must keep near-duplicate cleaning enabled. Compare its held-out result with the currently deployed model's recorded Keras test accuracy of `0.8091872930526733`. Do not deploy a materially worse result without investigation.

Production inference does not require TensorFlow. The Django backend uses `ai-edge-litert` and the artifacts under `backend/models/disease/`.

