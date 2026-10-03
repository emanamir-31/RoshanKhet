from django.core.management.base import BaseCommand
from apps.recommendations.models import Disease,DiseaseRecommendation
from apps.market_prices.models import Commodity,MandiMarket
class Command(BaseCommand):
    help="Create the supported wheat disease reference catalog with non-prescriptive guidance."
    def handle(self,*args,**opts):
        records=[
            ("Healthy","healthy","HEALTHY","No supported wheat disease was identified.","LOW"),
            ("Aphid","aphid","APHID","Possible aphid-related crop stress.","MODERATE"),
            ("Stem Rust","stem-rust","STEM_RUST","Possible black/stem rust symptoms.","HIGH"),
            ("Blast","blast","BLAST","Possible wheat blast symptoms.","HIGH"),
            ("Leaf Rust","leaf-rust","LEAF_RUST","Possible brown/leaf rust symptoms.","MODERATE"),
            ("Common Root Rot","common-root-rot","COMMON_ROOT_ROT","Possible common root rot symptoms.","HIGH"),
            ("Fusarium Head Blight","fusarium-head-blight","FUSARIUM_HEAD_BLIGHT","Possible Fusarium head blight symptoms.","HIGH"),
            ("Leaf Blight","leaf-blight","LEAF_BLIGHT","Possible leaf blight symptoms.","MODERATE"),
            ("Mildew","mildew","MILDEW","Possible mildew symptoms.","MODERATE"),
            ("Mite","mite","MITE","Possible mite-related crop stress.","MODERATE"),
            ("Septoria","septoria","SEPTORIA","Possible Septoria symptoms.","MODERATE"),
            ("Smut","smut","SMUT","Possible smut symptoms.","HIGH"),
            ("Stem Fly","stem-fly","STEM_FLY","Possible stem fly damage.","MODERATE"),
            ("Tan Spot","tan-spot","TAN_SPOT","Possible tan spot symptoms.","MODERATE"),
            ("Stripe Rust","stripe-rust","STRIPE_RUST","Possible yellow/stripe rust symptoms.","HIGH"),
        ]
        for name,slug,code,description,urgency in records:
            disease,_=Disease.objects.update_or_create(slug=slug,defaults={"name":name,"code":code,"crop_type":"Wheat","description":description,"symptoms":"Confirm visible symptoms through field inspection before acting on an image result.","causes":"Causes vary by condition, crop stage, weather, and field history.","is_active":True})
            DiseaseRecommendation.objects.update_or_create(disease=disease,defaults={"description":"Image classification is decision support and not a standalone diagnosis.","prevention":"Monitor the crop, use locally recommended resistant varieties, and follow regional extension guidance.","management":"Record affected area and crop stage, isolate uncertainty, and consult a qualified agricultural extension professional.","treatment":"Use only locally registered treatments selected by a qualified professional after field confirmation.","urgency":urgency,"notes":"No chemical product or dosage is prescribed by RoshanKhet."})
        Commodity.objects.update_or_create(slug="wheat",defaults={"name":"Wheat","category":"Crop","unit":"PKR/40kg","is_active":True})
        for external_id,name,city in [("MOCK-LHR-01","Lahore Demo Mandi","Lahore"),("MOCK-RWP-01","Rawalpindi Demo Mandi","Rawalpindi"),("MOCK-MUL-01","Multan Demo Mandi","Multan")]:
            MandiMarket.objects.update_or_create(external_id=external_id,defaults={"name":name,"city":city,"district":city,"province":"Punjab","is_active":True})
        self.stdout.write(self.style.SUCCESS("Initial reference data seeded."))
