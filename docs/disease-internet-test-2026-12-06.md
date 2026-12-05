# Internet wheat disease smoke test ? 6 December 2026

Service-level test of deployed TFLite predictor and live Gemini wheat screening, plus production upload validator and accepted disease reference lookup. Not a browser/app UI or authenticated HTTP end-to-end test. Raw model predictions on blocked uploads are diagnostic-only and would not be displayed by the app.

Model: `mobilenetv3-c2de49a91d8e`. Confidence threshold: 50%; minimum top-two margin: 10%. Wheat validator: configured Gemini provider. Upload limit: 5 MB.

15 distinct source-labeled photos (14 new, plus the previously tested USDA stripe-rust image). Selection was made before predictions. Original files were downloaded without cropping or changing thresholds; production RGB/bilinear 224?224 preprocessing was used. Raw disease inference was also run for photos that the workflow would block, strictly for diagnosis of model behavior.

Raw top prediction correct: **4/15 (26.7%)** in this sample only.

Upload-aware workflow: **2 correct diagnoses, 2 wrong diagnoses, 5 low-confidence results, 4 wheat-verification uncertain results, 2 upload rejections**. No download or Gemini availability failures occurred. All four accepted upload-valid predictions resolve to active disease/recommendation records.

| ID | Source label | Raw model prediction | Model score | Wheat verified | Upload-aware outcome |
|---|---|---|---:|---|---|
| 1 | Yellow Rust | Septoria | 36.6% | Yes | Low confidence |
| 2 | Yellow Rust | Brown Rust | 29.7% | Yes | Low confidence |
| 3 | Yellow Rust | Common Root Rot | 38.9% | Yes | Low confidence |
| 4 | Septoria | Tan spot | 59.0% | Uncertain | Wheat unverified |
| 5 | Septoria | Tan spot | 40.6% | Yes | File exceeds 5 MB |
| 6 | Mildew | Tan spot | 80.2% | Uncertain | Wheat unverified |
| 7 | Mildew | Septoria | 99.5% | Yes | File exceeds 5 MB |
| 8 | Mildew | Mildew | 46.2% | Uncertain | Wheat unverified |
| 9 | Fusarium Head Blight | Septoria | 43.6% | Yes | Low confidence |
| 10 | Fusarium Head Blight | Blast | 90.7% | Yes | Wrong diagnosis |
| 11 | Fusarium Head Blight | Blast | 32.1% | Yes | Low confidence |
| 12 | Yellow Rust | Yellow Rust | 76.9% | Yes | Correct diagnosis |
| 13 | Tan spot | Tan spot | 67.5% | Uncertain | Wheat unverified |
| 14 | Black Rust | Black Rust | 96.1% | Yes | Correct diagnosis |
| 15 | Yellow Rust | Brown Rust | 59.3% | Yes | Wrong diagnosis |

A model score is not a measured probability that the diagnosis is correct. Notable failure: image 10 (source Fusarium Head Blight) was accepted as Blast at 90.7%. Image 7 (source Mildew) scored Septoria at 99.5%, but its original file exceeds the upload limit and would be rejected. Threshold increases alone cannot remove every confident error.

## Sources and reproducibility

Expected-label aliases: stripe rust ? Yellow Rust; stem rust ? Black Rust; powdery mildew ? Mildew; scab ? Fusarium Head Blight. The mixed Septoria/leaf-rust photo and oat photos were excluded. Source labels are taken from university/USDA captions, not independently confirmed by a plant pathologist. Source pages and SHA256 hashes are retained in the JSON.

| ID | Source page | Original photo | Downloaded dimensions |
|---|---|---|---|
| 1 | [PNW stripe rust](https://pnwhandbooks.org/node/3710/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-stripe-rust-yellow-rust/wheatstriperustcmo2013.jpg) | 1500?1121 |
| 2 | [PNW stripe rust](https://pnwhandbooks.org/node/3710/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-stripe-rust-yellow-rust/wheatstriperustheadcmo2013.jpg) | 840?1125 |
| 3 | [PNW stripe rust](https://pnwhandbooks.org/node/3710/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-stripe-rust-yellow-rust/wheatstriperusthead.jpg) | 500?192 |
| 4 | [PNW Septoria](https://pnwhandbooks.org/plantdisease/host-disease/wheat-triticum-aestivum-septoria-tritici-blotch) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-septoria-leaf-blotch-and-glume-blotch/176.jpg) | 504?320 |
| 5 | [PNW Septoria](https://pnwhandbooks.org/plantdisease/host-disease/wheat-triticum-aestivum-septoria-tritici-blotch) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-septoria-tritici-blotch/wheatseptoriaheadpowelsonbox160-012.jpg) | 1951?3136 |
| 6 | [PNW powdery mildew](https://pnwhandbooks.org/node/3702/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-powdery-mildew/175.jpg) | 504?331 |
| 7 | [PNW powdery mildew](https://pnwhandbooks.org/node/3702/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-powdery-mildew/wheatpowderymildewpowelsonbox160-009.jpg) | 3111?2047 |
| 8 | [PNW powdery mildew](https://pnwhandbooks.org/node/3702/print) | [Photo](https://pnwhandbooks.org/sites/pnwhandbooks/files/plant/images/wheat-triticum-aestivum-powdery-mildew/wheatpowderymildewhammbox160-011.jpg) | 1389?1952 |
| 9 | [LSU scab1jpg](https://www.lsuagcenter.com/topics/crops/wheatoats/small-grains-breeding-and-performance-data/disease-and-insect-pictures) | [Photo](https://www.lsuagcenter.com/~/media/system/9/3/3/a/933a17ea1f68258ab7f826ba3611f083/scab1jpg.jpg) | 1990?1370 |
| 10 | [LSU scab2jpg](https://www.lsuagcenter.com/topics/crops/wheatoats/small-grains-breeding-and-performance-data/disease-and-insect-pictures) | [Photo](https://www.lsuagcenter.com/~/media/system/9/3/3/a/933a17ea1f68258ab7f826ba3611f083/scab2jpg.jpg) | 1280?960 |
| 11 | [LSU scab3jpg](https://www.lsuagcenter.com/topics/crops/wheatoats/small-grains-breeding-and-performance-data/disease-and-insect-pictures) | [Photo](https://www.lsuagcenter.com/~/media/system/9/3/3/a/933a17ea1f68258ab7f826ba3611f083/scab3jpg.jpg) | 4608?3072 |
| 12 | [LSU strust1jpg](https://www.lsuagcenter.com/topics/crops/wheatoats/small-grains-breeding-and-performance-data/disease-and-insect-pictures) | [Photo](https://www.lsuagcenter.com/~/media/system/9/3/3/a/933a17ea1f68258ab7f826ba3611f083/strust1jpg.jpg) | 3264?2448 |
| 13 | [Kentucky tan spot](https://ipm.mgcafe.uky.edu/content/tan-spot-wheat) | [Photo](https://ipm.mgcafe.uky.edu/files/inline-images/wheat_tanspot.png?itok=-9RPvh00) | 219?147 |
| 14 | [USDA stem rust](https://www.ars.usda.gov/oc/images/photos/nov07/d939-1/) | [Photo](https://www.ars.usda.gov/ARSUserFiles/oc/graphics/photos/nov07/d939-1.jpg) | 640?592 |
| 15 | [USDA stripe rust (previous example)](https://www.ars.usda.gov/oc/images/photos/feb13/d517-1/) | [Photo](https://www.ars.usda.gov/ARSUserFiles/oc/graphics/photos/feb13/d517-1.jpg) | 640?480 |

## Limits

- Small purposive internet sample covering six classes; not representative accuracy or an independent benchmark. Training-data overlap unknown.
- All photos are diseased wheat according to source captions/pages; no healthy or non-wheat controls.
- Two original files exceed the configured 5 MB upload limit. Raw model results retained for diagnostic comparison; originals would be rejected before inference.
- No retraining, threshold changes, or application database writes performed.

The correct next investigation is an original Keras/TFLite parity and training-preprocessing check, followed by independent per-class evaluation and data/model improvement. This batch does not establish the cause of the errors.

Raw results: [disease-internet-test-2026-12-06.json](disease-internet-test-2026-12-06.json). Downloaded photos and ad-hoc runner remain locally under ignored `backend/media/manual-tests/`.
