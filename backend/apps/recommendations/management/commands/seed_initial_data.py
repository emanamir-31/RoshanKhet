from django.core.management.base import BaseCommand
from apps.recommendations.models import Disease,DiseaseRecommendation
from apps.recommendations.disease_catalog import DISEASE_CATALOG
from apps.market_prices.models import Commodity,MandiMarket
class Command(BaseCommand):
    help="Create the supported wheat disease reference catalog with non-prescriptive guidance."
    def handle(self,*args,**opts):
        for name,slug,code,description,urgency in DISEASE_CATALOG:
            disease=Disease.objects.filter(code=code).first() or Disease.objects.filter(slug=slug).first()
            if disease is None: disease=Disease(code=code,slug=slug)
            disease.name=name; disease.slug=slug; disease.code=code; disease.crop_type="Wheat"; disease.description=description
            disease.symptoms="Confirm visible symptoms through field inspection before acting on an image result."
            disease.causes="Causes vary by condition, crop stage, weather, and field history."; disease.is_active=True; disease.save()
            DiseaseRecommendation.objects.update_or_create(disease=disease,defaults={"description":"Image classification is decision support and not a standalone diagnosis.","prevention":"Monitor the crop, use locally recommended resistant varieties, and follow regional extension guidance.","management":"Record affected area and crop stage, isolate uncertainty, and consult a qualified agricultural extension professional.","treatment":"Use only locally registered treatments selected by a qualified professional after field confirmation.","urgency":urgency,"notes":"No chemical product or dosage is prescribed by RoshanKhet."})
        Commodity.objects.update_or_create(slug="wheat",defaults={"name":"Wheat","category":"Crop","unit":"PKR/40kg","is_active":True})
        for external_id,name,city in [("MOCK-LHR-01","Lahore Demo Mandi","Lahore"),("MOCK-RWP-01","Rawalpindi Demo Mandi","Rawalpindi"),("MOCK-MUL-01","Multan Demo Mandi","Multan")]:
            MandiMarket.objects.update_or_create(external_id=external_id,defaults={"name":name,"city":city,"district":city,"province":"Punjab","is_active":True})
        self.stdout.write(self.style.SUCCESS("Initial reference data seeded."))
