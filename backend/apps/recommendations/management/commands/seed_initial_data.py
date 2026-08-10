from django.core.management.base import BaseCommand
from apps.recommendations.models import Disease,DiseaseRecommendation
from apps.market_prices.models import Commodity,MandiMarket
class Command(BaseCommand):
    help="Create demo wheat disease records with intentionally non-prescriptive guidance."
    def handle(self,*args,**opts):
        records=[("Healthy","healthy","HEALTHY","No visible supported wheat disease was identified.","LOW"),("Stem Rust","stem-rust","STEM_RUST","A demo reference entry for possible stem rust symptoms.","HIGH"),("Leaf Rust","leaf-rust","LEAF_RUST","A demo reference entry for possible leaf rust symptoms.","MODERATE"),("Stripe Rust","stripe-rust","STRIPE_RUST","A demo reference entry for possible stripe rust symptoms.","HIGH")]
        for name,slug,code,description,urgency in records:
            disease,_=Disease.objects.update_or_create(slug=slug,defaults={"name":name,"code":code,"crop_type":"Wheat","description":description,"symptoms":"Educational placeholder pending verification by an agricultural expert.","causes":"Reference information pending expert review.","is_active":True})
            DiseaseRecommendation.objects.update_or_create(disease=disease,defaults={"description":"Safe educational demo guidance only.","prevention":"Monitor crop condition and seek locally verified agronomic guidance.","management":"Record observations and consult a qualified agricultural extension professional.","treatment":"No chemical product or dosage is prescribed by this demo dataset.","urgency":urgency,"notes":"Must be reviewed by an agricultural expert before production use."})
        Commodity.objects.update_or_create(slug="wheat",defaults={"name":"Wheat","category":"Crop","unit":"PKR/40kg","is_active":True})
        for external_id,name,city in [("MOCK-LHR-01","Lahore Demo Mandi","Lahore"),("MOCK-RWP-01","Rawalpindi Demo Mandi","Rawalpindi"),("MOCK-MUL-01","Multan Demo Mandi","Multan")]:
            MandiMarket.objects.update_or_create(external_id=external_id,defaults={"name":name,"city":city,"district":city,"province":"Punjab","is_active":True})
        self.stdout.write(self.style.SUCCESS("Initial demo data seeded."))
