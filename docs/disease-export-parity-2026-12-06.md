# Disease export and preprocessing check ? 6 December 2026

**Finding: Keras and TFLite agree on all 15 tested photos. The original notebook preprocessing does not recover correct classification on this small internet sample.**

## Checks performed

- Loaded the deployed `.keras` safely with `compile=False`, `safe_mode=True`, and called it with `training=False` to disable augmentation and dropout. TensorFlow 2.21.0.
- Compared Keras and the production LiteRT interpreter using exactly the same production input tensor for each of the 15 photos.
- Repeated the export comparison using the original notebook input pipeline: TensorFlow RGB decode, default bilinear resize to 224?224, float32 values in 0?255.
- Matched class indices against the original training class mapping, and checked deployed Keras/TFLite/class-name files against the supplied deployment candidate by SHA256. All match.
- Inspected the saved model: normalization is embedded (`x / 127.5 - 1`). The backend correctly supplies 0?255 pixels; adding division by 255 would introduce an error.
- Verified all 15 image hashes and reproduced every previous production TFLite top prediction. No Gemini calls, model replacement, threshold changes, or database writes were needed.

## Results

| Check | Result |
|---|---|
| Keras/TFLite top-class agreement, production preprocessing | 15/15 |
| Keras/TFLite top-class agreement, notebook preprocessing | 15/15 |
| Largest absolute difference between export output scores | 0.0000020862 |
| Output vectors within atol=0.0001, rtol=0.0001 | 15/15 for both pipelines |
| Correct source-label predictions, production preprocessing | 4/15 (26.7%) |
| Correct source-label predictions, notebook preprocessing | 3/15 (20.0%) |
| Top predictions changed between input pipelines | 6/15 |

Scores below are raw diagnostic model outputs. They are not necessarily diagnoses the app would display: wheat verification, confidence thresholds and file-size validation still apply.

| ID | Source label | Production prediction | Score | Notebook prediction | Score |
|---|---|---|---:|---|---:|
| 1 | Yellow Rust | Septoria | 36.6% | Mildew | 32.3% |
| 2 | Yellow Rust | Brown Rust | 29.7% | Blast | 32.0% |
| 3 | Yellow Rust | Common Root Rot | 38.9% | Common Root Rot | 39.8% |
| 4 | Septoria | Tan spot | 59.0% | Leaf Blight | 51.9% |
| 5 | Septoria | Tan spot | 40.6% | Blast | 39.1% |
| 6 | Mildew | Tan spot | 80.2% | Tan spot | 79.0% |
| 7 | Mildew | Septoria | 99.5% | Septoria | 98.7% |
| 8 | Mildew | Mildew | 46.2% | Mildew | 47.3% |
| 9 | Fusarium Head Blight | Septoria | 43.6% | Septoria | 25.3% |
| 10 | Fusarium Head Blight | Blast | 90.7% | Blast | 71.4% |
| 11 | Fusarium Head Blight | Blast | 32.1% | Mite | 33.4% |
| 12 | Yellow Rust | Yellow Rust | 76.9% | Black Rust | 78.7% |
| 13 | Tan spot | Tan spot | 67.5% | Tan spot | 65.4% |
| 14 | Black Rust | Black Rust | 96.1% | Black Rust | 94.9% |
| 15 | Yellow Rust | Brown Rust | 59.3% | Brown Rust | 41.5% |

## Interpretation

These measurements provide no evidence that conversion to TFLite caused the observed errors on these photos. Both saved models make the same predictions when given identical inputs. Class mapping and pixel scaling also match the supplied training artifacts.

There is a real preprocessing implementation difference: Pillow RGB decoding/EXIF correction and bilinear resize in production, versus TensorFlow decoding and resize in the notebook. The pipeline comparison includes decoding, resizing and orientation handling together; it does not isolate resize alone. Predictions are sensitive to this difference, but restoring the notebook pipeline still yields only 3 correct predictions here. This is not evidence for changing production preprocessing as an accuracy fix.

The common trained model therefore still fails on most of this selected sample under its original input pipeline. Dataset/label quality, training choices and differences between training and field photos remain candidates for investigation; this check does not identify which is responsible. A small hand-selected six-class batch cannot establish overall accuracy or independently measure generalization.

The next model-improvement step requires a verified independent labeled evaluation set, an audit of recurring class confusions, and comparison of retrained candidates on that fixed set. No production model or threshold was changed during this investigation.

## Reproduction and evidence

Run from the repository root:

```powershell
.\.venv-ml\Scripts\python.exe tools/disease_training/check_export_parity.py
```

- [Full numerical output and artifact provenance](disease-export-parity-2026-12-06.json)
- [Original internet batch and photo sources](disease-internet-test-2026-12-06.md)
- Original notebook: `C:/Users/abdul/Downloads/RoshanKhet_Local_Training.ipynb`; zero-based cells 203, 214, 215 and 220. It explicitly creates this deployment candidate. Notebook SHA256: `dc8177a8e8d121f21d2f241437119359a3218dac3f42922618aac11f634565c4`.
- The supplied historical 1,374-image result file also records matching Keras/TFLite top predictions for all rows. This was inspected, not rerun, and is supplementary evidence only.
