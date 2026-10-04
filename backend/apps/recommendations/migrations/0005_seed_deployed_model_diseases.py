from django.db import migrations


# Frozen here so future catalog edits cannot change historical migration behavior.
RECORDS = (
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


def seed_model_diseases(apps, schema_editor):
    Disease = apps.get_model("recommendations", "Disease")
    Recommendation = apps.get_model("recommendations", "DiseaseRecommendation")
    for name, slug, code, description, urgency in RECORDS:
        disease = Disease.objects.filter(code=code).first() or Disease.objects.filter(slug=slug).first()
        if disease is None:
            disease = Disease(code=code, slug=slug)
        disease.name = name
        disease.slug = slug
        disease.code = code
        disease.crop_type = "Wheat"
        disease.description = description
        disease.symptoms = "Confirm visible symptoms through field inspection before acting on an image result."
        disease.causes = "Causes vary by condition, crop stage, weather, and field history."
        disease.is_active = True
        disease.save()
        Recommendation.objects.update_or_create(disease=disease, defaults={
            "description": "Image classification is decision support and not a standalone diagnosis.",
            "prevention": "Monitor the crop, use locally recommended resistant varieties, and follow regional extension guidance.",
            "management": "Record affected area and crop stage, isolate uncertainty, and consult a qualified agricultural extension professional.",
            "treatment": "Use only locally registered treatments selected by a qualified professional after field confirmation.",
            "urgency": urgency,
            "notes": "No chemical product or dosage is prescribed by RoshanKhet.",
        })


class Migration(migrations.Migration):
    dependencies = [("recommendations", "0004_alter_disease_options")]
    operations = [migrations.RunPython(seed_model_diseases, migrations.RunPython.noop)]
