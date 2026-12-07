from datetime import date
from io import BytesIO

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.crops.models import Crop
from apps.farms.models import Farm
from apps.inventory.models import InventoryItem
from apps.market_prices.models import PriceWatch
from apps.market_prices.services.ingestion import ingest
from apps.marketplace.models import Listing
from apps.notifications.models import Notification
from apps.orders.models import Order
from apps.payments.services.payments import initiate
from apps.admin_api.models import AdminAuditLog


pytestmark = pytest.mark.django_db


def user(email, role="FARMER"):
    return User.objects.create_user(email=email, full_name=email, role=role)


def client(owner):
    result = APIClient(); result.force_authenticate(owner); return result


def farm(owner):
    return Farm.objects.create(owner=owner, name="Farm", area=10, area_unit="ACRE", district="Lahore", province="Punjab")


def image(name="image.png", size=(20, 20)):
    output=BytesIO(); Image.new("RGB",size,"green").save(output,"PNG")
    return SimpleUploadedFile(name,output.getvalue(),content_type="image/png")


def test_profile_activity_returns_scoped_summaries():
    farmer=user("farmer@example.com"); other=user("other@example.com"); buyer=user("buyer@example.com","BUYER")
    own_crop=Crop.objects.create(farm=farm(farmer),crop_type="Wheat",status="HARVESTED",actual_harvest_date=date(2026,5,1))
    Crop.objects.create(farm=farm(other),crop_type="Rice",status="HARVESTED",actual_harvest_date=date(2026,5,1))
    listing=Listing.objects.create(seller=farmer,title="Wheat",category="CROP",price=10,quantity=10,quantity_unit="kg",city="Lahore",district="Lahore",province="Punjab")
    Order.objects.create(buyer=buyer,seller=farmer,listing=listing,quantity=1,unit_price=10,total_amount=10)
    data=client(farmer).get("/api/profiles/me/activity/").data
    assert [item["public_id"] for item in data["harvests"]]==[own_crop.public_id]
    assert [item["public_id"] for item in data["listings"]]==[listing.public_id]
    assert data["orders"]==[]


def test_crop_area_and_dates_are_validated():
    farmer=user("farmer@example.com"); target=farm(farmer); c=client(farmer)
    base={"farm":str(target.public_id),"crop_type":"Wheat","sowing_date":"2026-02-01"}
    assert c.post("/api/crops/",{**base,"area":"11"}).status_code==400
    assert c.post("/api/crops/",{**base,"actual_harvest_date":"2026-01-01"}).status_code==400
    result=c.post("/api/crops/",{**base,"area":"5"}); assert result.status_code==201 and result.data["area"]=="5.00"


def test_community_image_validation_rejects_corrupt_upload():
    farmer=user("farmer@example.com")
    corrupt=SimpleUploadedFile("bad.png",b"not-image",content_type="image/png")
    assert client(farmer).post("/api/community/posts/",{"content":"Help","image":corrupt},format="multipart").status_code==400


class PriceProvider:
    def __init__(self,value): self.value=value
    def fetch_prices(self):
        return [{"commodity_slug":"wheat","commodity_name":"Wheat","unit":"PKR/40kg","market_external_id":"LHR","market_name":"Lahore","city":"Lahore","district":"Lahore","province":"Punjab","price_date":"2026-02-01","source":"test","average_price":self.value}]


def test_price_ingestion_notifies_matching_watch_once_on_meaningful_change():
    buyer=user("buyer@example.com","BUYER"); ingest(PriceProvider("100"))
    from apps.market_prices.models import Commodity
    PriceWatch.objects.create(user=buyer,commodity=Commodity.objects.get(slug="wheat"),city="Lahore",percentage_threshold=5)
    summary=ingest(PriceProvider("110")); assert summary["notifications"]==1
    assert Notification.objects.filter(user=buyer,type="PRICE").count()==1
    ingest(PriceProvider("110")); assert Notification.objects.filter(user=buyer,type="PRICE").count()==1


def test_price_watch_threshold_enforces_client_range_server_side():
    buyer=user("watch-buyer@example.com","BUYER")
    ingest(PriceProvider("100"))
    from apps.market_prices.models import Commodity
    commodity=str(Commodity.objects.get(slug="wheat").public_id)
    api=client(buyer)
    for value in ("0", "-1", "100.01", "1000", "1.234"):
        assert api.post("/api/market-prices/watches/", {"commodity":commodity,"percentage_threshold":value}).status_code==400
    assert api.post("/api/market-prices/watches/", {"commodity":commodity,"percentage_threshold":"0.01","city":"Lahore"}).status_code==201
    assert api.post("/api/market-prices/watches/", {"commodity":commodity,"percentage_threshold":"100","city":"Multan"}).status_code==201


def test_failed_price_provider_preserves_existing_prices():
    ingest(PriceProvider("100"))
    class FailedProvider:
        def fetch_prices(self): raise TimeoutError("provider timeout")
    from apps.market_prices.models import MarketPrice
    summary=ingest(FailedProvider())
    assert summary["provider_error"] is True and MarketPrice.objects.count()==1


def test_successful_payment_has_safe_receipt_and_inventory_storage_metadata(development_payment_settings):
    seller=user("seller@example.com"); buyer=user("buyer@example.com","BUYER")
    listing=Listing.objects.create(seller=seller,title="Wheat",category="CROP",price=100,quantity=10,quantity_unit="kg",city="Lahore",district="Lahore",province="Punjab",status="ACTIVE")
    order=Order.objects.create(buyer=buyer,seller=seller,listing=listing,quantity=1,unit_price=100,total_amount=100)
    tx,_=initiate(order,buyer,"SUCCESS")
    receipt=client(buyer).get(f"/api/payments/{tx.public_id}/receipt/")
    assert receipt.status_code==200 and receipt.data["status"]=="SUCCESS" and "provider_metadata" not in receipt.data
    item=client(seller).post("/api/inventory/",{"item_type":"HARVESTED_WHEAT","name":"Batch","unit":"kg","storage_location":"Warehouse 1","storage_date":"2026-05-01","batch_reference":"WH-001","quality_status":"GOOD"})
    assert item.status_code==201 and item.data["batch_reference"]=="WH-001"


def test_sensitive_admin_action_creates_immutable_audit_record():
    admin=user("admin@example.com","ADMIN"); target=user("target@example.com","BUYER")
    result=client(admin).post(f"/api/admin/users/{target.public_id}/suspend/")
    assert result.status_code==200
    entry=AdminAuditLog.objects.get()
    assert entry.actor==admin and entry.action=="user.suspended" and entry.target_public_id==str(target.public_id)
