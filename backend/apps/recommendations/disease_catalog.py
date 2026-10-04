"""Canonical reference data for every output of the deployed wheat model."""

DISEASE_CATALOG = (
    ("Healthy", "healthy", "HEALTHY", "No supported wheat disease was identified.", "LOW"),
    ("Aphid", "aphid", "APHID", "Possible aphid-related crop stress.", "MODERATE"),
    ("Stem Rust", "stem-rust", "STEM_RUST", "Possible black/stem rust symptoms.", "HIGH"),
    ("Blast", "blast", "BLAST", "Possible wheat blast symptoms.", "HIGH"),
    ("Leaf Rust", "leaf-rust", "LEAF_RUST", "Possible brown/leaf rust symptoms.", "MODERATE"),
    ("Common Root Rot", "common-root-rot", "COMMON_ROOT_ROT", "Possible common root rot symptoms.", "HIGH"),
    ("Fusarium Head Blight", "fusarium-head-blight", "FUSARIUM_HEAD_BLIGHT", "Possible Fusarium head blight symptoms.", "HIGH"),
    ("Leaf Blight", "leaf-blight", "LEAF_BLIGHT", "Possible leaf blight symptoms.", "MODERATE"),
    ("Mildew", "mildew", "MILDEW", "Possible mildew symptoms.", "MODERATE"),
    ("Mite", "mite", "MITE", "Possible mite-related crop stress.", "MODERATE"),
    ("Septoria", "septoria", "SEPTORIA", "Possible Septoria symptoms.", "MODERATE"),
    ("Smut", "smut", "SMUT", "Possible smut symptoms.", "HIGH"),
    ("Stem Fly", "stem-fly", "STEM_FLY", "Possible stem fly damage.", "MODERATE"),
    ("Tan Spot", "tan-spot", "TAN_SPOT", "Possible tan spot symptoms.", "MODERATE"),
    ("Stripe Rust", "stripe-rust", "STRIPE_RUST", "Possible yellow/stripe rust symptoms.", "HIGH"),
)

MODEL_DISEASE_CODES = frozenset(record[2] for record in DISEASE_CATALOG)
