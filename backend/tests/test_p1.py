from datetime import date,timedelta
from decimal import Decimal
from io import BytesIO
import pytest
from PIL import Image
from django.core.files.uploadedfile import SimpleUploadedFile
from django.core.management import call_command
from django.db import IntegrityError,transaction
from django.utils import timezone
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.farms.models import Farm
from apps.crops.models import Crop
from apps.recommendations.models import Disease,DiseaseRecommendation
from apps.disease_detection.models import DiseaseScan
from apps.disease_detection.services.inference import DeterministicMockDiseasePredictor
from apps.disease_detection.services.quality_validation import DeterministicMockImageScreeningProvider
from apps.market_prices.models import Commodity,MandiMarket,MarketPrice
from apps.market_prices.services.ingestion import ingest

pytestmark=pytest.mark.django_db
def user(email,role="FARMER"): return User.objects.create_user(email=email,password="Strong-pass-123",full_name=email,role=role)
def auth(u): c=APIClient(); c.force_authenticate(u); return c
def crop(u): f=Farm.objects.create(owner=u,name="Farm",area=2,area_unit="ACRE",district="Lahore",province="Punjab"); return Crop.objects.create(farm=f,crop_type="Wheat",status="ACTIVE")
def picture(name="leaf.png",fmt="PNG",size=(32,32)):
    data=BytesIO(); Image.new("RGB",size,"green").save(data,fmt); return SimpleUploadedFile(name,data.getvalue(),content_type=f"image/{fmt.lower()}")
@pytest.fixture
def seeded(): call_command("seed_initial_data",verbosity=0)

def test_seed_creates_supported_diseases_recommendations_and_is_idempotent():
    call_command("seed_initial_data",verbosity=0); call_command("seed_initial_data",verbosity=0)
    assert set(Disease.objects.values_list("code",flat=True))=={"HEALTHY","APHID","STEM_RUST","BLAST","LEAF_RUST","COMMON_ROOT_ROT","FUSARIUM_HEAD_BLIGHT","LEAF_BLIGHT","MILDEW","MITE","SEPTORIA","SMUT","STEM_FLY","TAN_SPOT","STRIPE_RUST"}
    assert Disease.objects.count()==15 and DiseaseRecommendation.objects.count()==15
    assert Disease.objects.get(code="LEAF_RUST").recommendation.notes

def test_deterministic_mock_predictor_contract():
    service=DeterministicMockDiseasePredictor(); first=service.predict(picture()); second=service.predict(picture())
    assert first==second and first.accepted and first.predicted_disease_code=="LEAF_RUST" and service.model_version=="mock-dev-v1"
    screening=DeterministicMockImageScreeningProvider(); assert screening.screen(picture())==screening.screen(picture())
    rejected=screening.screen(picture("blurry.png")); assert not rejected.accepted and rejected.rejection_code=="IMAGE_BLURRY"

def test_disease_analysis_security_mapping_and_rejected_storage(seeded,tmp_path,settings):
    settings.MEDIA_ROOT=tmp_path; one,two=user("one@example.com"),user("two@example.com"); own,foreign=crop(one),crop(two); c=auth(one)
    accepted=c.post("/api/disease-detection/analyze/",{"crop":str(own.public_id),"image":picture(),"capture_source":"CAMERA"},format="multipart")
    assert accepted.status_code==201 and accepted.data["accepted"]; scan=DiseaseScan.objects.get(public_id=accepted.data["scan"]["public_id"])
    assert scan.farmer==one and scan.disease.code=="LEAF_RUST" and scan.model_version=="mock-dev-v1" and accepted.data["scan"]["recommendation"]
    rejected=c.post("/api/disease-detection/analyze/",{"crop":str(own.public_id),"image":picture("blurry.png"),"capture_source":"GALLERY"},format="multipart")
    assert rejected.status_code==422 and rejected.data["code"]=="IMAGE_BLURRY"; bad=DiseaseScan.objects.get(public_id=rejected.data["scan"]["public_id"]); assert bad.disease is None and bad.predicted_disease is None and bad.confidence is None
    assert c.post("/api/disease-detection/analyze/",{"crop":str(foreign.public_id),"image":picture(),"capture_source":"CAMERA"},format="multipart").status_code==400
    assert auth(user("buyer@example.com","BUYER")).post("/api/disease-detection/analyze/",{},format="multipart").status_code==403
    assert APIClient().post("/api/disease-detection/analyze/",{},format="multipart").status_code==401

def test_real_basic_image_validation(seeded,tmp_path,settings):
    settings.MEDIA_ROOT=tmp_path; farmer=user("farmer@example.com"); c=auth(farmer); target=crop(farmer); url="/api/disease-detection/analyze/"; base={"crop":str(target.public_id),"capture_source":"CAMERA"}
    assert c.post(url,base,format="multipart").status_code==400
    assert c.post(url,{**base,"image":SimpleUploadedFile("fake.jpg",b"not-image",content_type="image/jpeg")},format="multipart").status_code==400
    assert c.post(url,{**base,"image":picture("leaf.bmp","BMP")},format="multipart").status_code==400
    settings.DISEASE_IMAGE_MAX_SIZE_MB=0; assert c.post(url,{**base,"image":picture()},format="multipart").status_code==400
    settings.DISEASE_IMAGE_MAX_SIZE_MB=5
    assert c.post(url,{**base,"image":picture("leaf.jpg","JPEG")},format="multipart").status_code==201
    assert c.post(url,{**base,"image":picture("leaf.png","PNG")},format="multipart").status_code==201

def test_history_scope_detail_filters_and_newest_first(seeded,tmp_path,settings):
    settings.MEDIA_ROOT=tmp_path; one,two=user("one@example.com"),user("two@example.com"); first_crop,second_crop=crop(one),crop(two); c1,c2=auth(one),auth(two)
    first=c1.post("/api/disease-detection/analyze/",{"crop":str(first_crop.public_id),"image":picture("first.png"),"capture_source":"CAMERA"},format="multipart").data["scan"]["public_id"]
    second=c1.post("/api/disease-detection/analyze/",{"crop":str(first_crop.public_id),"image":picture("second.png"),"capture_source":"CAMERA"},format="multipart").data["scan"]["public_id"]
    foreign=c2.post("/api/disease-detection/analyze/",{"crop":str(second_crop.public_id),"image":picture("foreign.png"),"capture_source":"CAMERA"},format="multipart").data["scan"]["public_id"]
    history=c1.get(f"/api/disease-detection/history/?crop={first_crop.public_id}&disease=LEAF_RUST&accepted=true"); ids=[x["public_id"] for x in history.data["results"]]
    assert ids==[second,first] and foreign not in ids; assert c1.get(f"/api/disease-detection/{first}/").status_code==200 and c1.get(f"/api/disease-detection/{foreign}/").status_code==404

def test_recommendation_list_and_detail(seeded):
    c=auth(user("farmer@example.com")); listed=c.get("/api/recommendations/diseases/"); detail=c.get("/api/recommendations/diseases/leaf-rust/")
    assert listed.status_code==200 and len(listed.data["results"])==15; assert detail.status_code==200 and detail.data["code"]=="LEAF_RUST" and detail.data["recommendation"]["treatment"]

class MutableProvider:
    def __init__(self,average="4000",malformed=False): self.average=average; self.malformed=malformed
    def fetch_prices(self):
        valid={"commodity_slug":"wheat","commodity_name":"Wheat","category":"Crop","unit":"PKR/40kg","market_external_id":"TEST-LHR","market_name":"Lahore Test Mandi","city":"Lahore","district":"Lahore","province":"Punjab","price_date":"2026-02-01","source":"test-provider","min_price":"3900","max_price":"4100","average_price":self.average}
        return [valid,{}] if self.malformed else [valid]

def test_market_models_decimal_duplicate_and_ingestion_summary():
    first=ingest(MutableProvider()); second=ingest(MutableProvider("4050",malformed=True)); row=MarketPrice.objects.get()
    assert first=={"fetched":1,"created":1,"updated":0,"skipped":0,"failed":0}; assert second=={"fetched":2,"created":0,"updated":1,"skipped":0,"failed":1}
    assert MarketPrice.objects.count()==1 and row.average_price==Decimal("4050.00") and isinstance(row.average_price,Decimal)
    with pytest.raises(IntegrityError):
        with transaction.atomic(): MarketPrice.objects.create(commodity=row.commodity,market=row.market,city="Lahore",district="Lahore",province="Punjab",average_price=1,price_date=row.price_date,source=row.source)

def create_price(commodity,market,day,value): return MarketPrice.objects.create(commodity=commodity,market=market,city=market.city,district=market.district,province=market.province,market_name=market.name,average_price=value,unit=commodity.unit,price_date=day,source="test")
def test_current_comparison_and_history_apis():
    wheat=Commodity.objects.create(name="Wheat",slug="wheat",unit="PKR/40kg"); rice=Commodity.objects.create(name="Rice",slug="rice",unit="PKR/40kg"); lhr=MandiMarket.objects.create(name="Lahore",normalized_name="lahore",source="AMIS",external_id="AMIS:1",city="Lahore",district="Lahore",province="Punjab"); rwp=MandiMarket.objects.create(name="Rawalpindi",normalized_name="rawalpindi",source="AMIS",external_id="AMIS:2",city="Rawalpindi",district="Rawalpindi",province="Punjab")
    create_price(wheat,lhr,date(2026,1,1),3900); latest=create_price(wheat,lhr,date(2026,1,3),4100); create_price(wheat,rwp,date(2026,1,2),4200); create_price(rice,lhr,date(2026,1,3),5000); MarketPrice.objects.filter(source="test").update(source="AMIS"); c=auth(user("buyer@example.com","BUYER"))
    current=c.get("/api/market-prices/current/?commodity=wheat&city=Lahore"); assert current.status_code==200 and len(current.data["results"])==1 and current.data["results"][0]["public_id"]==str(lhr.public_id) and current.data["results"][0]["price_date"]=="2026-01-03"
    compare=c.get("/api/market-prices/compare/?commodity=wheat"); assert compare.status_code==200 and [x["city"] for x in compare.data["prices"]]==["Lahore","Rawalpindi"] and all(x["commodity"]["slug"]=="wheat" for x in compare.data["prices"])
    history=c.get("/api/market-prices/history/?commodity=wheat&date_from=2026-01-02&date_to=2026-01-03"); assert history.status_code==200 and [x["price_date"] for x in history.data["results"]]==["2026-01-02","2026-01-03"]
