#!/usr/bin/env python3
"""
RoshanKhet local wheat-disease trainer.

Based on the supplied RoshanKhet notebook:
- Kaggle dataset: kushagra3204/wheat-plant-diseases
- 15 classes
- exact SHA256 deduplication
- strong perceptual near-duplicate cleanup (pHash Hamming <= 4)
- 70/15/15 stratified train/val/test split
- MobileNetV3Large, ImageNet weights, include_preprocessing=True
- frozen-backbone phase + fine-tuning phase
- class-specific 95%-precision thresholds
- Keras, float32 TFLite, optimized TFLite, manifest, reports

Recommended local Python: 3.11 or 3.12.
"""

from __future__ import annotations

import argparse
import hashlib
import itertools
import json
import math
import os
import random
import shutil
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

import imagehash
import networkx as nx
import numpy as np
import pandas as pd
from PIL import Image
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from tqdm.auto import tqdm

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")
import tensorflow as tf

DATASET_SLUG = "kushagra3204/wheat-plant-diseases"
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

CLASS_MAPPING = {
    "aphid": "Aphid",
    "black_rust": "Black Rust",
    "blast": "Blast",
    "brown_rust": "Brown Rust",
    "common_root_rot": "Common Root Rot",
    "fusarium_head_blight": "Fusarium Head Blight",
    "healthy": "Healthy",
    "leaf_blight": "Leaf Blight",
    "mildew": "Mildew",
    "mite": "Mite",
    "septoria": "Septoria",
    "smut": "Smut",
    "stem_fly": "Stem fly",
    "tan_spot": "Tan spot",
    "yellow_rust": "Yellow Rust",
}

SEED = 42
IMG_SIZE = (224, 224)
BATCH_SIZE = 32
TARGET_PRECISION = 0.95
MIN_PREDICTIONS = 10


def seed_everything(seed=SEED):
    random.seed(seed)
    np.random.seed(seed)
    tf.random.set_seed(seed)


def normalize_class_name(folder_name: str) -> str:
    name = folder_name.lower()
    for suffix in ["_test_valid", "_valid", "_test"]:
        name = name.replace(suffix, "")
    name = name.replace(" ", "_")
    if name not in CLASS_MAPPING:
        raise ValueError(f"Unknown class folder: {folder_name}")
    return CLASS_MAPPING[name]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1024 * 1024):
            h.update(chunk)
    return h.hexdigest()


def download_kaggle(dataset_root: Path):
    dataset_root.mkdir(parents=True, exist_ok=True)
    print("Downloading Kaggle dataset:", DATASET_SLUG)
    cmd = [
        sys.executable, "-m", "kaggle", "datasets", "download",
        "-d", DATASET_SLUG, "-p", str(dataset_root), "--unzip"
    ]
    subprocess.run(cmd, check=True)


def locate_data_dir(dataset_root: Path) -> Path:
    candidates = [
        dataset_root / "data",
        dataset_root,
    ]
    for candidate in candidates:
        if all((candidate / s).exists() for s in ("train", "valid", "test")):
            return candidate
    for candidate in dataset_root.rglob("*"):
        if candidate.is_dir() and all((candidate / s).exists() for s in ("train", "valid", "test")):
            return candidate
    raise FileNotFoundError(
        f"Could not find train/valid/test below {dataset_root}. "
        "Use --dataset-root pointing to the extracted dataset directory."
    )


def collect_catalogue(data_dir: Path) -> pd.DataFrame:
    records = []
    for split_name in ("train", "valid", "test"):
        split_dir = data_dir / split_name
        for class_dir in sorted(split_dir.iterdir()):
            if not class_dir.is_dir():
                continue
            class_name = normalize_class_name(class_dir.name)
            for image_path in class_dir.rglob("*"):
                if image_path.suffix.lower() not in IMAGE_EXTENSIONS:
                    continue
                records.append({
                    "path": str(image_path.resolve()),
                    "original_split": split_name,
                    "class_name": class_name,
                    "sha256": sha256_file(image_path),
                })
    df = pd.DataFrame(records)
    if df.empty:
        raise RuntimeError("No images found.")
    return df


def exact_clean(df: pd.DataFrame) -> pd.DataFrame:
    hash_class_counts = df.groupby("sha256")["class_name"].nunique()
    conflicting_hashes = set(hash_class_counts[hash_class_counts > 1].index)
    df_clean = df[~df["sha256"].isin(conflicting_hashes)].copy()
    df_unique = (
        df_clean.sort_values(["class_name", "original_split", "path"])
        .drop_duplicates(subset=["sha256"], keep="first")
        .reset_index(drop=True)
    )
    return df_unique


def integrity_clean(df: pd.DataFrame, audit_dir: Path) -> pd.DataFrame:
    bad = []
    for _, row in tqdm(df.iterrows(), total=len(df), desc="Image integrity"):
        path = Path(row["path"])
        try:
            with Image.open(path) as img:
                img.verify()
            with Image.open(path) as img:
                img.convert("RGB")
        except Exception as e:
            bad.append({"path": str(path), "class_name": row["class_name"], "error": str(e)})
    pd.DataFrame(bad).to_csv(audit_dir / "bad_images.csv", index=False)
    bad_paths = {x["path"] for x in bad}
    return df[~df["path"].isin(bad_paths)].copy().reset_index(drop=True)


def phash_clean(df: pd.DataFrame, audit_dir: Path) -> pd.DataFrame:
    work = df.copy()
    phashes = []
    for _, row in tqdm(work.iterrows(), total=len(work), desc="Calculating pHash"):
        with Image.open(row["path"]) as img:
            phashes.append(str(imagehash.phash(img.convert("RGB"), hash_size=8)))
    work["phash"] = phashes
    work["phash_int"] = work["phash"].apply(lambda x: int(x, 16))

    hash_values = work["phash_int"].tolist()
    segments = [(0, 13), (13, 26), (26, 39), (39, 52), (52, 64)]
    buckets = defaultdict(list)
    for idx, value in enumerate(hash_values):
        for segment_id, (start, end) in enumerate(segments):
            width = end - start
            segment_value = (value >> start) & ((1 << width) - 1)
            buckets[(segment_id, segment_value)].append(idx)

    candidate_pairs = set()
    for indexes in buckets.values():
        if len(indexes) >= 2:
            for a, b in itertools.combinations(indexes, 2):
                candidate_pairs.add((min(a, b), max(a, b)))

    near_rows = []
    for a, b in tqdm(candidate_pairs, desc="Near-duplicate check"):
        distance = (hash_values[a] ^ hash_values[b]).bit_count()
        if distance <= 4:
            ra, rb = work.iloc[a], work.iloc[b]
            near_rows.append({
                "path_a": ra["path"], "path_b": rb["path"],
                "class_a": ra["class_name"], "class_b": rb["class_name"],
                "distance": distance,
                "same_class": ra["class_name"] == rb["class_name"],
            })

    near_df = pd.DataFrame(near_rows)
    near_df.to_csv(audit_dir / "near_duplicate_pairs.csv", index=False)

    G = nx.Graph()
    for _, row in work.iterrows():
        G.add_node(row["path"], class_name=row["class_name"])
    for _, row in near_df.iterrows():
        G.add_edge(row["path_a"], row["path_b"], distance=int(row["distance"]))

    keep_paths = []
    ambiguous_paths = set()
    same_label_removed = set()

    for component in nx.connected_components(G):
        paths = sorted(component)
        labels = {G.nodes[p]["class_name"] for p in paths}
        if len(paths) == 1:
            keep_paths.append(paths[0])
        elif len(labels) > 1:
            ambiguous_paths.update(paths)
        else:
            keep_paths.append(paths[0])
            same_label_removed.update(paths[1:])

    pd.DataFrame({"path": sorted(ambiguous_paths)}).to_csv(
        audit_dir / "removed_near_duplicate_conflicts.csv", index=False
    )
    pd.DataFrame({"path": sorted(same_label_removed)}).to_csv(
        audit_dir / "removed_same_label_near_duplicates.csv", index=False
    )

    final = work[work["path"].isin(set(keep_paths))].copy().reset_index(drop=True)
    return final.drop(columns=["phash_int"], errors="ignore")


def make_splits(df, out_dir):
    train_df, temp_df = train_test_split(
        df, test_size=0.30, stratify=df["class_name"], random_state=SEED
    )
    val_df, test_df = train_test_split(
        temp_df, test_size=0.50, stratify=temp_df["class_name"], random_state=SEED
    )
    classes = sorted(df["class_name"].unique().tolist())
    class_to_index = {name: i for i, name in enumerate(classes)}
    for frame in (train_df, val_df, test_df):
        frame["label"] = frame["class_name"].map(class_to_index).astype("int32")

    split_dir = out_dir / "splits"
    split_dir.mkdir(parents=True, exist_ok=True)
    train_df.to_csv(split_dir / "train.csv", index=False)
    val_df.to_csv(split_dir / "val.csv", index=False)
    test_df.to_csv(split_dir / "test.csv", index=False)
    return train_df, val_df, test_df, classes, class_to_index


def load_image(path, label):
    image = tf.io.read_file(path)
    image = tf.io.decode_image(image, channels=3, expand_animations=False)
    image.set_shape([None, None, 3])
    image = tf.image.resize(image, IMG_SIZE)
    image = tf.cast(image, tf.float32)
    return image, label


def dataframe_to_dataset(df, training=False):
    ds = tf.data.Dataset.from_tensor_slices(
        (df["path"].astype(str).values, df["label"].values)
    )
    if training:
        ds = ds.shuffle(len(df), seed=SEED, reshuffle_each_iteration=True)
    ds = ds.map(load_image, num_parallel_calls=tf.data.AUTOTUNE)
    ds = ds.batch(BATCH_SIZE).prefetch(tf.data.AUTOTUNE)
    return ds


def build_model(num_classes):
    base = tf.keras.applications.MobileNetV3Large(
        input_shape=(224, 224, 3),
        include_top=False,
        weights="imagenet",
        include_preprocessing=True,
    )
    base.trainable = False

    inputs = tf.keras.Input(shape=(224, 224, 3))
    x = base(inputs, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    x = tf.keras.layers.Dropout(0.30)(x)
    outputs = tf.keras.layers.Dense(num_classes, activation="softmax")(x)
    model = tf.keras.Model(inputs, outputs)

    model.compile(
        optimizer=tf.keras.optimizers.Adam(1e-3),
        loss="sparse_categorical_crossentropy",
        metrics=["accuracy"],
    )
    return model, base


def callbacks(checkpoint_dir, log_dir, prefix):
    checkpoint_dir.mkdir(parents=True, exist_ok=True)
    log_dir.mkdir(parents=True, exist_ok=True)
    return [
        tf.keras.callbacks.ModelCheckpoint(
            str(checkpoint_dir / f"{prefix}_best.keras"),
            monitor="val_accuracy", mode="max", save_best_only=True, verbose=1
        ),
        tf.keras.callbacks.ModelCheckpoint(
            str(checkpoint_dir / f"{prefix}_latest.keras"),
            save_best_only=False, verbose=0
        ),
        tf.keras.callbacks.ModelCheckpoint(
            str(checkpoint_dir / f"{prefix}_epoch_{{epoch:02d}}.keras"),
            save_best_only=False, verbose=0
        ),
        tf.keras.callbacks.EarlyStopping(
            monitor="val_loss", patience=5, restore_best_weights=True, verbose=1
        ),
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=0.3, patience=2, min_lr=1e-6, verbose=1
        ),
        tf.keras.callbacks.CSVLogger(str(log_dir / f"{prefix}.csv"), append=True),
    ]


def compute_thresholds(model, val_ds, class_names):
    ys, probs = [], []
    for images, labels in val_ds:
        p = model.predict(images, verbose=0)
        ys.extend(labels.numpy())
        probs.extend(p)
    y_true = np.asarray(ys)
    probabilities = np.asarray(probs)
    y_pred = np.argmax(probabilities, axis=1)
    confidence = np.max(probabilities, axis=1)

    thresholds = {}
    rows = []
    for class_idx, class_name in enumerate(class_names):
        best_threshold = None
        best_count = 0
        achieved_precision = None
        for threshold in np.arange(0.70, 0.991, 0.01):
            mask = (y_pred == class_idx) & (confidence >= threshold)
            count = int(mask.sum())
            if count < MIN_PREDICTIONS:
                continue
            precision = float((y_true[mask] == class_idx).mean())
            if precision >= TARGET_PRECISION:
                best_threshold = round(float(threshold), 2)
                best_count = count
                achieved_precision = precision
                break
        thresholds[class_name] = best_threshold
        rows.append({
            "class": class_name, "threshold": best_threshold,
            "predictions": best_count, "precision": achieved_precision,
        })
    return thresholds, pd.DataFrame(rows)


def evaluate_model(model, test_ds, class_names, eval_dir):
    eval_dir.mkdir(parents=True, exist_ok=True)
    loss, acc = model.evaluate(test_ds, verbose=1)
    ys, preds = [], []
    for images, labels in test_ds:
        probs = model.predict(images, verbose=0)
        ys.extend(labels.numpy())
        preds.extend(np.argmax(probs, axis=1))
    report = classification_report(
        ys, preds, target_names=class_names, output_dict=True, zero_division=0
    )
    cm = confusion_matrix(ys, preds)
    (eval_dir / "classification_report.json").write_text(
        json.dumps(report, indent=2), encoding="utf-8"
    )
    np.save(eval_dir / "confusion_matrix.npy", cm)
    return float(loss), float(acc)


def export_tflite(model, tflite_dir):
    tflite_dir.mkdir(parents=True, exist_ok=True)

    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    float_model = converter.convert()
    float_path = tflite_dir / "roshan_khet_disease_float32.tflite"
    float_path.write_bytes(float_model)

    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    optimized = converter.convert()
    optimized_path = tflite_dir / "roshan_khet_disease_optimized.tflite"
    optimized_path.write_bytes(optimized)

    return float_path, optimized_path


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset-root", type=Path, default=Path("dataset"))
    parser.add_argument("--output", type=Path, default=Path("training_output"))
    parser.add_argument("--download-kaggle", action="store_true")
    parser.add_argument("--skip-near-duplicate-cleaning", action="store_true")
    parser.add_argument("--epochs", type=int, default=12)
    parser.add_argument("--finetune-epochs", type=int, default=15)
    parser.add_argument("--unfreeze-last", type=int, default=40)
    args = parser.parse_args()

    seed_everything()
    out = args.output.resolve()
    for d in ["audit", "checkpoints", "models", "tflite", "logs", "config", "evaluation", "deployment"]:
        (out / d).mkdir(parents=True, exist_ok=True)

    if args.download_kaggle:
        download_kaggle(args.dataset_root)

    data_dir = locate_data_dir(args.dataset_root.resolve())
    print("Dataset:", data_dir)

    df = collect_catalogue(data_dir)
    df.to_csv(out / "audit" / "all_images_before_cleaning.csv", index=False)

    df = exact_clean(df)
    df = integrity_clean(df, out / "audit")
    if not args.skip_near_duplicate_cleaning:
        df = phash_clean(df, out / "audit")

    df.to_csv(out / "audit" / "final_clean_dataset.csv", index=False)

    train_df, val_df, test_df, classes, class_to_index = make_splits(df, out)
    (out / "config" / "class_mapping.json").write_text(
        json.dumps(class_to_index, indent=2), encoding="utf-8"
    )

    config = {
        "image_size": [224, 224],
        "channels": 3,
        "batch_size": BATCH_SIZE,
        "seed": SEED,
        "base_model": "MobileNetV3Large",
        "include_preprocessing": True,
        "train_split": 0.70,
        "val_split": 0.15,
        "test_split": 0.15,
        "dataset_slug": DATASET_SLUG,
    }
    (out / "config" / "training_config.json").write_text(
        json.dumps(config, indent=2), encoding="utf-8"
    )

    train_ds = dataframe_to_dataset(train_df, training=True)
    val_ds = dataframe_to_dataset(val_df)
    test_ds = dataframe_to_dataset(test_df)

    model, base = build_model(len(classes))

    print("\n=== Phase 1: frozen backbone ===")
    model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=args.epochs,
        callbacks=callbacks(out / "checkpoints", out / "logs", "phase1"),
    )

    print("\n=== Phase 2: fine-tuning ===")
    base.trainable = True
    unfreeze = max(1, min(args.unfreeze_last, len(base.layers)))
    for layer in base.layers[:-unfreeze]:
        layer.trainable = False

    model.compile(
        optimizer=tf.keras.optimizers.Adam(1e-5),
        loss="sparse_categorical_crossentropy",
        metrics=["accuracy"],
    )
    model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=args.finetune_epochs,
        callbacks=callbacks(out / "checkpoints", out / "logs", "finetune"),
    )

    final_model_path = out / "models" / "roshan_khet_disease_mobilenetv3.keras"
    model.save(final_model_path)

    test_loss, test_accuracy = evaluate_model(
        model, test_ds, classes, out / "evaluation"
    )

    thresholds, threshold_df = compute_thresholds(model, val_ds, classes)
    threshold_df.to_csv(out / "evaluation" / "class_thresholds.csv", index=False)

    decision_config = {
        "target_precision": TARGET_PRECISION,
        "minimum_validation_predictions": MIN_PREDICTIONS,
        "class_thresholds": thresholds,
        "unsupported_high_confidence_classes": [
            c for c, t in thresholds.items() if t is None
        ],
    }
    (out / "config" / "disease_decision_config.json").write_text(
        json.dumps(decision_config, indent=2), encoding="utf-8"
    )

    float_path, optimized_path = export_tflite(model, out / "tflite")

    manifest = {
        "model": optimized_path.name,
        "input_width": 224,
        "input_height": 224,
        "input_channels": 3,
        "input_dtype": "float32",
        "num_classes": len(classes),
        "classes": classes,
        "decision_thresholds": thresholds,
        "keras_test_accuracy": test_accuracy,
        "keras_test_loss": test_loss,
        "model_version": "1.0.0",
        "architecture": "MobileNetV3Large",
        "include_preprocessing": True,
    }
    (out / "tflite" / "deployment_manifest.json").write_text(
        json.dumps(manifest, indent=2), encoding="utf-8"
    )

    deployment = out / "deployment"
    for p in [
        final_model_path,
        optimized_path,
        float_path,
        out / "config" / "class_mapping.json",
        out / "config" / "disease_decision_config.json",
        out / "tflite" / "deployment_manifest.json",
    ]:
        shutil.copy2(p, deployment / p.name)

    zip_base = shutil.make_archive(str(out / "RoshanKhet_disease_deployment"), "zip", deployment)

    print("\n=== COMPLETE ===")
    print("Clean images :", len(df))
    print("Train/Val/Test:", len(train_df), len(val_df), len(test_df))
    print("Test accuracy:", f"{test_accuracy:.4f}")
    print("Keras model  :", final_model_path)
    print("TFLite       :", optimized_path)
    print("Deployment   :", zip_base)
    print("\nDo not accept this run automatically. Compare its held-out test performance")
    print("with the previous notebook run (~0.8092 test accuracy).")


if __name__ == "__main__":
    main()
