#!/usr/bin/env python3
"""Validate the deployed Roshan Khet TFLite model on a labeled held-out set.

This script deliberately imports the production predictor so image preparation,
TFLite execution, class mapping, and the current decision policy cannot drift.
It does not modify the model or production thresholds.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import sys
from collections import Counter, defaultdict
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[2]
BACKEND_ROOT = REPO_ROOT / "backend"
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from apps.disease_detection.services.tflite_provider import TFLiteDiseasePredictor


CONFIDENCE_THRESHOLDS = (0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90)
MARGIN_THRESHOLDS = (0.05, 0.10, 0.15, 0.20, 0.25)
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}
RESULT_FIELDS = (
    "filename", "actual_class", "predicted_class", "top1_confidence",
    "top2_class", "top2_confidence", "confidence_margin",
    "classification_status", "prediction_correct",
)
THRESHOLD_FIELDS = (
    "confidence_threshold", "margin_threshold", "coverage",
    "rejection_rate", "accepted_accuracy", "wrong_predictions_accepted",
)


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--test-csv", type=Path, help="CSV containing path and class_name/actual_class columns")
    source.add_argument("--test-dir", type=Path, help="Directory containing one subdirectory per class")
    parser.add_argument("--data-root", type=Path, help="Base for relative image paths in --test-csv")
    parser.add_argument("--model", type=Path, default=BACKEND_ROOT / "models/disease/roshan_khet_mobilenetv3.tflite")
    parser.add_argument("--class-names", type=Path, default=BACKEND_ROOT / "models/disease/class_names.json")
    parser.add_argument("--metadata", type=Path, default=BACKEND_ROOT / "models/disease/metadata.json")
    parser.add_argument("--min-confidence", type=float, default=0.50)
    parser.add_argument("--min-margin", type=float, default=0.10)
    parser.add_argument("--output-dir", type=Path, default=REPO_ROOT / "docs")
    parser.add_argument("--allow-empty", action="store_true", help="Write blocked/header-only artifacts when no split is available")
    return parser.parse_args()


def normalize_label(value, classes):
    key = "_".join(str(value).strip().casefold().replace("-", "_").split())
    lookup = {
        "_".join(name.casefold().replace("-", "_").split()): name
        for name in classes
    }
    try:
        return lookup[key]
    except KeyError as exc:
        raise ValueError(f"Unknown class label {value!r}; expected one of {classes}") from exc


def discover_source():
    csv_candidates = (
        REPO_ROOT / "tools/disease_training/training_output/splits/test.csv",
        REPO_ROOT / "training_output/splits/test.csv",
        REPO_ROOT / "dataset/splits/test.csv",
    )
    for candidate in csv_candidates:
        if candidate.is_file():
            return "csv", candidate
    dir_candidates = (
        REPO_ROOT / "tools/disease_training/dataset/test",
        REPO_ROOT / "dataset/test",
    )
    for candidate in dir_candidates:
        if candidate.is_dir():
            return "dir", candidate
    return None, None


def records_from_csv(csv_path, data_root, classes):
    with csv_path.open(newline="", encoding="utf-8-sig") as handle:
        reader = csv.DictReader(handle)
        fields = set(reader.fieldnames or ())
        path_column = next((name for name in ("path", "filename", "image", "image_path") if name in fields), None)
        class_column = next((name for name in ("class_name", "actual_class", "label_name", "class") if name in fields), None)
        if not path_column or not class_column:
            raise ValueError("Test CSV must contain a path/filename column and a class_name/actual_class column.")
        base = data_root.resolve() if data_root else csv_path.resolve().parent
        records = []
        for line, row in enumerate(reader, start=2):
            raw_path = Path(row[path_column])
            image_path = raw_path if raw_path.is_absolute() else base / raw_path
            if not image_path.is_file():
                raise FileNotFoundError(f"Image from CSV line {line} does not exist: {image_path}")
            records.append((image_path, normalize_label(row[class_column], classes)))
    return records


def records_from_directory(test_dir, classes):
    records = []
    for class_dir in sorted(path for path in test_dir.iterdir() if path.is_dir()):
        actual = normalize_label(class_dir.name, classes)
        for image_path in sorted(class_dir.rglob("*")):
            if image_path.suffix.casefold() in IMAGE_EXTENSIONS:
                records.append((image_path, actual))
    return records


def evaluate(records, predictor):
    rows = []
    for number, (image_path, actual) in enumerate(records, start=1):
        with image_path.open("rb") as image:
            result = predictor.predict(image)
        top1 = result.alternatives[0]
        top2 = result.alternatives[1]
        margin = float(top1["confidence"]) - float(top2["confidence"])
        rows.append({
            "filename": str(image_path.resolve()),
            "actual_class": actual,
            "predicted_class": result.predicted_disease_name,
            "top1_confidence": float(top1["confidence"]),
            "top2_class": top2["name"],
            "top2_confidence": float(top2["confidence"]),
            "confidence_margin": margin,
            "classification_status": result.inference_status,
            "prediction_correct": result.predicted_disease_name == actual,
        })
        if number % 100 == 0:
            print(f"Evaluated {number}/{len(records)} images", flush=True)
    return rows


def safe_ratio(numerator, denominator):
    return numerator / denominator if denominator else math.nan


def metrics_for(rows, confidence, margin):
    total = len(rows)
    classified = [row for row in rows if row["top1_confidence"] >= confidence and row["confidence_margin"] >= margin]
    correct = sum(bool(row["prediction_correct"]) for row in classified)
    return {
        "confidence_threshold": confidence,
        "margin_threshold": margin,
        "coverage": safe_ratio(len(classified), total),
        "rejection_rate": safe_ratio(total - len(classified), total),
        "accepted_accuracy": safe_ratio(correct, len(classified)),
        "wrong_predictions_accepted": len(classified) - correct,
    }


def threshold_sweep(rows):
    return [
        metrics_for(rows, confidence, margin)
        for confidence in CONFIDENCE_THRESHOLDS
        for margin in MARGIN_THRESHOLDS
    ]


def class_statistics(rows, classes):
    grouped = defaultdict(list)
    for row in rows:
        grouped[row["actual_class"]].append(row)
    output = []
    for name in classes:
        items = grouped[name]
        classified = [row for row in items if row["classification_status"] == "CLASSIFIED"]
        correct_classified = sum(bool(row["prediction_correct"]) for row in classified)
        output.append({
            "class": name,
            "total_images": len(items),
            "classified_images": len(classified),
            "unclassified_images": len(items) - len(classified),
            "correct_classified_images": correct_classified,
            "incorrect_classified_images": len(classified) - correct_classified,
            "accuracy_among_classified": safe_ratio(correct_classified, len(classified)),
            "rejection_rate": safe_ratio(len(items) - len(classified), len(items)),
            "average_top1_confidence": safe_ratio(sum(row["top1_confidence"] for row in items), len(items)),
            "average_margin": safe_ratio(sum(row["confidence_margin"] for row in items), len(items)),
            "raw_accuracy": safe_ratio(sum(bool(row["prediction_correct"]) for row in items), len(items)),
        })
    return output


def recommend_threshold(sweep, current_coverage):
    minimum_coverage = max(0.50, current_coverage * 0.80)
    candidates = [row for row in sweep if not math.isnan(row["accepted_accuracy"]) and row["coverage"] >= minimum_coverage]
    if not candidates:
        candidates = [row for row in sweep if not math.isnan(row["accepted_accuracy"])]
    if not candidates:
        return None, minimum_coverage
    candidates.sort(key=lambda row: (row["accepted_accuracy"], row["coverage"], -row["wrong_predictions_accepted"]), reverse=True)
    return candidates[0], minimum_coverage


def format_percent(value):
    return "N/A" if math.isnan(value) else f"{value:.2%}"


def write_csv(path, fields, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def write_report(path, rows, classes, sweep, source_description, current_confidence, current_margin):
    total = len(rows)
    if not total:
        path.write_text(
            "# Disease validation report\n\n"
            "**Status: BLOCKED — no held-out labeled test split was found.**\n\n"
            "The repository was searched for `training_output/splits/test.csv`, a labeled test directory, "
            "and equivalent dataset artifacts. None is present. No accuracy, coverage, rejection, class, "
            "threshold, or confusion metrics can be calculated honestly without labeled images.\n\n"
            "Restore the original split and run:\n\n"
            "```powershell\n"
            "python tools/disease_training/validate_model.py --test-csv <path-to-test.csv> --data-root <image-root>\n"
            "```\n\n"
            "Alternatively, use `--test-dir <directory>` where each immediate subdirectory is a exported class.\n\n"
            "This evaluator validates only the closed-set wheat disease classifier. It does not validate "
            "non-wheat or out-of-distribution rejection.\n",
            encoding="utf-8",
        )
        return

    overall_accuracy = safe_ratio(sum(bool(row["prediction_correct"]) for row in rows), total)
    current = metrics_for(rows, current_confidence, current_margin)
    rejected = [row for row in rows if row["classification_status"] == "UNCLASSIFIED"]
    incorrectly_rejected = sum(bool(row["prediction_correct"]) for row in rejected)
    per_class = class_statistics(rows, classes)
    populated = [item for item in per_class if item["total_images"]]
    strongest = sorted(populated, key=lambda item: (item["raw_accuracy"], item["accuracy_among_classified"]), reverse=True)
    weakest = sorted(populated, key=lambda item: (item["raw_accuracy"], item["accuracy_among_classified"]))
    confusion = Counter(
        (row["actual_class"], row["predicted_class"])
        for row in rows if not row["prediction_correct"]
    )
    recommendation, minimum_coverage = recommend_threshold(sweep, current["coverage"])

    lines = [
        "# Disease validation report", "",
        f"**Source:** `{source_description}`", "",
        f"**Images evaluated:** {total}", "",
        "**Benchmark status:** experimental data supplied with the candidate; not an independent benchmark.", "",
        "**Scope:** closed-set classification of the 15 exported classes. This does not validate non-wheat rejection.", "",
        "## Overall results", "",
        "| Metric | Result |", "|---|---:|",
        f"| Overall argmax accuracy | {format_percent(overall_accuracy)} |",
        f"| Coverage at {current_confidence:.2f}/{current_margin:.2f} | {format_percent(current['coverage'])} |",
        f"| Rejection rate | {format_percent(current['rejection_rate'])} |",
        f"| Accuracy among accepted predictions | {format_percent(current['accepted_accuracy'])} |",
        f"| Incorrectly accepted predictions | {current['wrong_predictions_accepted']} |",
        f"| Rejected images whose argmax was correct | {incorrectly_rejected} |", "",
        "## Per-class results", "",
        "| Class | Total | Classified | Unclassified | Correct classified | Incorrect classified | Accepted accuracy | Rejection | Avg top1 | Avg margin |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for item in per_class:
        lines.append(
            f"| {item['class']} | {item['total_images']} | {item['classified_images']} | {item['unclassified_images']} | "
            f"{item['correct_classified_images']} | {item['incorrect_classified_images']} | "
            f"{format_percent(item['accuracy_among_classified'])} | {format_percent(item['rejection_rate'])} | "
            f"{format_percent(item['average_top1_confidence'])} | {format_percent(item['average_margin'])} |"
        )
    lines.extend(["", "## Common confusions", "", "| Actual | Predicted | Count |", "|---|---|---:|"])
    if confusion:
        for (actual, predicted), count in confusion.most_common():
            lines.append(f"| {actual} | {predicted} | {count} |")
    else:
        lines.append("| None | None | 0 |")

    lines.extend(["", "## Strongest and weakest classes", ""])
    lines.append("**Strongest:** " + ", ".join(f"{item['class']} ({format_percent(item['raw_accuracy'])})" for item in strongest[:5]))
    lines.append("")
    lines.append("**Weakest:** " + ", ".join(f"{item['class']} ({format_percent(item['raw_accuracy'])})" for item in weakest[:5]))
    lines.extend(["", "## Threshold recommendation", ""])
    if recommendation:
        lines.extend([
            f"Recommended for further review: **confidence {recommendation['confidence_threshold']:.2f}, margin {recommendation['margin_threshold']:.2f}**.", "",
            f"At that point: coverage {format_percent(recommendation['coverage'])}, accepted accuracy {format_percent(recommendation['accepted_accuracy'])}, "
            f"and {recommendation['wrong_predictions_accepted']} wrong predictions accepted.", "",
            f"Selection heuristic: maximize accepted accuracy among sweep points retaining at least {format_percent(minimum_coverage)} coverage "
            "(80% of current coverage, with a 50% floor), then prefer higher coverage. This is a recommendation only; production settings were not changed.",
        ])
    else:
        lines.append("No threshold recommendation could be computed because no sweep point classified an image.")
    lines.extend(["", "Full per-image results are in `disease-validation-results.csv`; all sweep points are in `disease-threshold-analysis.csv`."])
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    args = parse_args()
    classes = json.loads(args.class_names.read_text(encoding="utf-8"))
    current_confidence = args.min_confidence
    current_margin = args.min_margin

    source_kind = "csv" if args.test_csv else "dir" if args.test_dir else None
    source_path = args.test_csv or args.test_dir
    if source_path is None:
        source_kind, source_path = discover_source()

    output_dir = args.output_dir.resolve()
    results_path = output_dir / "disease-validation-results.csv"
    thresholds_path = output_dir / "disease-threshold-analysis.csv"
    report_path = output_dir / "disease-validation-report.md"

    if source_path is None:
        if not args.allow_empty:
            raise SystemExit("No held-out split found. Supply --test-csv or --test-dir (or use --allow-empty for blocked artifacts).")
        rows = []
        sweep = []
        source_description = "not available"
    else:
        source_path = source_path.resolve()
        predictor = TFLiteDiseasePredictor(
            args.model, args.class_names, args.metadata,
            min_confidence=current_confidence, min_margin=current_margin,
        )
        records = (
            records_from_csv(source_path, args.data_root, classes)
            if source_kind == "csv"
            else records_from_directory(source_path, classes)
        )
        if not records:
            raise SystemExit(f"No labeled images found in {source_path}")
        rows = evaluate(records, predictor)
        sweep = threshold_sweep(rows)
        source_description = str(source_path)

    write_csv(results_path, RESULT_FIELDS, rows)
    write_csv(thresholds_path, THRESHOLD_FIELDS, sweep)
    output_dir.mkdir(parents=True, exist_ok=True)
    write_report(report_path, rows, classes, sweep, source_description, current_confidence, current_margin)
    print(f"Wrote {results_path}")
    print(f"Wrote {thresholds_path}")
    print(f"Wrote {report_path}")
    return 0 if rows else 2


if __name__ == "__main__":
    raise SystemExit(main())
