# Disease validation report

**Source:** `C:\Users\abdul\RoshanKhet\backend\models\disease\tflite_test_results.csv`
**Images evaluated:** 1374
**Benchmark status:** experimental data supplied with the candidate; not an independent benchmark.

**Scope:** closed-set classification of the 15 exported classes. This does not validate non-wheat rejection.

## Overall results

| Metric | Result |
|---|---:|
| Overall argmax accuracy | 87.41% |
| Coverage at 0.50/0.10 | 91.34% |
| Rejection rate | 8.66% |
| Accuracy among accepted predictions | 92.27% |
| Incorrectly accepted predictions | 97 |
| Rejected images whose argmax was correct | 43 |

## Per-class results

| Class | Total | Classified | Unclassified | Correct classified | Incorrect classified | Accepted accuracy | Rejection | Avg top1 | Avg margin |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Aphid | 112 | 106 | 6 | 98 | 8 | 92.45% | 5.36% | 89.25% | 82.59% |
| Black Rust | 42 | 34 | 8 | 27 | 7 | 79.41% | 19.05% | 73.60% | 58.97% |
| Blast | 72 | 66 | 6 | 60 | 6 | 90.91% | 8.33% | 87.33% | 80.69% |
| Brown Rust | 169 | 157 | 12 | 141 | 16 | 89.81% | 7.10% | 87.59% | 80.62% |
| Common Root Rot | 75 | 67 | 8 | 65 | 2 | 97.01% | 10.67% | 85.08% | 75.82% |
| Fusarium Head Blight | 83 | 81 | 2 | 78 | 3 | 96.30% | 2.41% | 94.64% | 91.91% |
| Healthy | 153 | 152 | 1 | 151 | 1 | 99.34% | 0.65% | 95.65% | 93.06% |
| Leaf Blight | 70 | 59 | 11 | 46 | 13 | 77.97% | 15.71% | 66.59% | 47.04% |
| Mildew | 118 | 109 | 9 | 100 | 9 | 91.74% | 7.63% | 83.63% | 74.58% |
| Mite | 99 | 87 | 12 | 81 | 6 | 93.10% | 12.12% | 82.13% | 70.92% |
| Septoria | 51 | 50 | 1 | 50 | 0 | 100.00% | 1.96% | 94.98% | 92.34% |
| Smut | 35 | 32 | 3 | 31 | 1 | 96.88% | 8.57% | 84.60% | 76.31% |
| Stem fly | 21 | 21 | 0 | 21 | 0 | 100.00% | 0.00% | 95.95% | 93.39% |
| Tan spot | 77 | 55 | 22 | 40 | 15 | 72.73% | 28.57% | 62.68% | 41.35% |
| Yellow Rust | 197 | 179 | 18 | 169 | 10 | 94.41% | 9.14% | 89.17% | 83.73% |

## Common confusions

| Actual | Predicted | Count |
|---|---|---:|
| Yellow Rust | Septoria | 8 |
| Tan spot | Leaf Blight | 7 |
| Brown Rust | Healthy | 7 |
| Brown Rust | Tan spot | 6 |
| Brown Rust | Black Rust | 6 |
| Leaf Blight | Tan spot | 6 |
| Yellow Rust | Healthy | 5 |
| Tan spot | Blast | 5 |
| Mildew | Tan spot | 5 |
| Yellow Rust | Brown Rust | 5 |
| Tan spot | Common Root Rot | 4 |
| Mite | Aphid | 4 |
| Common Root Rot | Tan spot | 4 |
| Tan spot | Aphid | 4 |
| Blast | Smut | 4 |
| Black Rust | Tan spot | 3 |
| Aphid | Tan spot | 3 |
| Mildew | Leaf Blight | 3 |
| Yellow Rust | Mildew | 3 |
| Leaf Blight | Brown Rust | 3 |
| Aphid | Leaf Blight | 3 |
| Blast | Tan spot | 3 |
| Black Rust | Brown Rust | 3 |
| Leaf Blight | Black Rust | 3 |
| Mite | Tan spot | 3 |
| Black Rust | Blast | 2 |
| Brown Rust | Leaf Blight | 2 |
| Smut | Common Root Rot | 2 |
| Leaf Blight | Smut | 2 |
| Mildew | Black Rust | 2 |
| Leaf Blight | Mildew | 2 |
| Mite | Common Root Rot | 2 |
| Yellow Rust | Aphid | 2 |
| Blast | Leaf Blight | 2 |
| Yellow Rust | Black Rust | 2 |
| Fusarium Head Blight | Blast | 2 |
| Common Root Rot | Mite | 2 |
| Blast | Common Root Rot | 1 |
| Aphid | Stem fly | 1 |
| Common Root Rot | Leaf Blight | 1 |
| Aphid | Black Rust | 1 |
| Septoria | Leaf Blight | 1 |
| Smut | Mite | 1 |
| Fusarium Head Blight | Mite | 1 |
| Yellow Rust | Blast | 1 |
| Tan spot | Stem fly | 1 |
| Healthy | Mildew | 1 |
| Aphid | Mite | 1 |
| Mildew | Healthy | 1 |
| Tan spot | Smut | 1 |
| Black Rust | Healthy | 1 |
| Black Rust | Leaf Blight | 1 |
| Tan spot | Septoria | 1 |
| Tan spot | Healthy | 1 |
| Mite | Smut | 1 |
| Black Rust | Septoria | 1 |
| Mildew | Septoria | 1 |
| Mildew | Brown Rust | 1 |
| Leaf Blight | Septoria | 1 |
| Aphid | Septoria | 1 |
| Tan spot | Yellow Rust | 1 |
| Leaf Blight | Aphid | 1 |
| Common Root Rot | Blast | 1 |
| Brown Rust | Common Root Rot | 1 |
| Fusarium Head Blight | Smut | 1 |
| Blast | Healthy | 1 |
| Leaf Blight | Blast | 1 |
| Aphid | Common Root Rot | 1 |
| Mildew | Mite | 1 |
| Mite | Stem fly | 1 |
| Mildew | Aphid | 1 |
| Mite | Black Rust | 1 |
| Aphid | Blast | 1 |
| Brown Rust | Septoria | 1 |
| Brown Rust | Aphid | 1 |
| Black Rust | Yellow Rust | 1 |

## Strongest and weakest classes

**Strongest:** Stem fly (100.00%), Healthy (99.35%), Septoria (98.04%), Fusarium Head Blight (95.18%), Smut (91.43%)

**Weakest:** Tan spot (67.53%), Black Rust (71.43%), Leaf Blight (72.86%), Blast (84.72%), Brown Rust (85.80%)

## Threshold recommendation

Recommended for further review: **confidence 0.70, margin 0.05**.

At that point: coverage 78.38%, accepted accuracy 96.94%, and 33 wrong predictions accepted.

Selection heuristic: maximize accepted accuracy among sweep points retaining at least 73.07% coverage (80% of current coverage, with a 50% floor), then prefer higher coverage. This is a recommendation only; production settings were not changed.

Full per-image results are in `disease-validation-results.csv`; all sweep points are in `disease-threshold-analysis.csv`.
