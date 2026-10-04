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

# Conservative, disease-specific field guidance. It intentionally avoids
# prescribing products or dosages without local field confirmation.
DISEASE_GUIDANCE = {
    "HEALTHY": ("Continue routine scouting and record this healthy baseline.", "Maintain balanced nutrition, clean seed, field hygiene, and suitable rotations.", "No disease treatment is indicated from this image; keep monitoring."),
    "APHID": ("Inspect leaf undersides and heads, estimate infestation, and check for beneficial insects.", "Control volunteer cereals and weeds, avoid unnecessary excess nitrogen, and scout early.", "Consult local thresholds before selecting a registered aphid control; protect pollinators and beneficial insects."),
    "STEM_RUST": ("Inspect stems and leaf sheaths for elongated reddish-brown pustules and notify extension staff if spread is rapid.", "Use locally resistant varieties, remove volunteer cereal hosts, and monitor regional rust alerts.", "Seek prompt field confirmation and use only locally registered rust management recommended for crop stage."),
    "BLAST": ("Inspect heads for bleaching and dark lesions, mark affected patches, and limit movement through wet fields.", "Use clean seed, recommended sowing dates, and locally resistant varieties where available.", "Obtain urgent laboratory or extension confirmation because blast can resemble other head diseases."),
    "LEAF_RUST": ("Check upper leaf surfaces for scattered orange-brown pustules and monitor spread onto flag leaves.", "Use resistant varieties, remove volunteer wheat, and follow local rust surveillance.", "Confirm in the field before using any locally registered rust treatment appropriate to crop stage."),
    "COMMON_ROOT_ROT": ("Examine crowns and roots from several plants for brown lesions and document affected patches.", "Use clean seed, crop rotation, balanced fertility, and practices that reduce plant stress.", "Improve field conditions where possible and ask extension staff about locally approved seed or root-disease measures."),
    "FUSARIUM_HEAD_BLIGHT": ("Inspect heads for premature bleaching and pink growth; keep suspect grain separate.", "Rotate away from cereal residues, manage residue, and use resistant varieties and clean seed.", "Seek prompt local advice; do not use visibly affected grain for food, feed, or seed without safety assessment."),
    "LEAF_BLIGHT": ("Compare lesions across multiple leaves and track whether symptoms move upward through the canopy.", "Use clean seed, rotate crops, manage infected residue, and avoid prolonged leaf wetness where practical.", "Confirm the causal disease before choosing any locally registered foliar management."),
    "MILDEW": ("Check for white powdery colonies and assess whether infection has reached upper leaves.", "Use resistant varieties, suitable spacing, and avoid excessive nitrogen and dense canopies.", "Base treatment on field severity, crop stage, and locally registered mildew guidance."),
    "MITE": ("Inspect leaves with magnification for mites, stippling, webbing, and edge-of-field patterns.", "Reduce dust and crop stress where practical and preserve natural enemies.", "Confirm mites are present before considering a locally registered control."),
    "SEPTORIA": ("Inspect lower and upper leaves for elongated lesions with small dark fruiting bodies.", "Use clean seed, resistant varieties, rotation, and residue management.", "Use crop stage and confirmed field severity when discussing registered options with extension staff."),
    "SMUT": ("Inspect affected heads, isolate suspect seed lots, and clean equipment after handling.", "Plant certified clean seed and use locally recommended resistant varieties and seed-health practices.", "Do not save affected grain as seed; obtain confirmation before selecting a registered seed treatment."),
    "STEM_FLY": ("Split affected stems to look for larvae or tunnelling and estimate patch distribution.", "Manage volunteer hosts, use suitable sowing timing, and conserve beneficial insects.", "Confirm the pest and local action threshold before applying any registered control."),
    "TAN_SPOT": ("Inspect leaves for tan oval lesions with yellow margins and sample several field areas.", "Rotate crops, manage infected residue, and use clean seed and resistant varieties.", "Confirm tan spot versus similar leaf diseases before choosing locally registered management."),
    "STRIPE_RUST": ("Look for yellow-orange pustules arranged in stripes and monitor flag leaves closely.", "Use resistant varieties, remove volunteer wheat, and follow regional rust alerts.", "Seek prompt field confirmation and apply only locally registered rust guidance appropriate to crop stage."),
}
