from decimal import Decimal
from io import BytesIO
import pytest
from PIL import Image
from django.core.files.uploadedfile import SimpleUploadedFile
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.marketplace.models import Listing,ListingImage
from apps.orders.models import Order
from apps.payments.models import PaymentTransaction
pytestmark=pytest.mark.django_db
PASSWORD="Strong-pass-123"
def user(email,role): return User.objects.create_user(email=email,password=PASSWORD,full_name=email,role=role)
def auth(u): c=APIClient(); c.force_authenticate(u); return c
def listing(seller,status="PENDING_APPROVAL",quantity=10,price=100,**extra): return Listing.objects.create(seller=seller,title=extra.get("title","Wheat"),description="Fresh crop",category=extra.get("category","CROP"),crop_type="Wheat",price=price,quantity=quantity,quantity_unit="kg",city=extra.get("city","Lahore"),district="Lahore",province="Punjab",status=status)
def image_file(name="listing.png"):
    output=BytesIO(); Image.new("RGB",(24,24),"green").save(output,"PNG"); return SimpleUploadedFile(name,output.getvalue(),content_type="image/png")
def place(buyer,item,quantity="2",**extra): return auth(buyer).post("/api/orders/",{"listing":str(item.public_id),"quantity":quantity,"delivery_address":"Village","contact_phone":"03000000000",**extra})

def test_listing_creation_roles_images_and_server_control(tmp_path,settings):
    settings.MEDIA_ROOT=tmp_path; farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); expert=user("expert@example.com","EXPERT"); other=user("other@example.com","FARMER")
    payload={"title":"Wheat Lot","description":"Good","category":"CROP","crop_type":"Wheat","price":"120","quantity":"8","quantity_unit":"kg","city":"Lahore","district":"Lahore","province":"Punjab","seller":str(other.public_id),"status":"ACTIVE","uploaded_images":[image_file()]}
    result=auth(farmer).post("/api/marketplace/listings/",payload,format="multipart"); assert result.status_code==201
    item=Listing.objects.get(public_id=result.data["public_id"]); assert item.seller==farmer and item.status=="PENDING_APPROVAL" and item.images.count()==1 and result.data["images"][0]["image"].startswith("http")
    assert auth(buyer).post("/api/marketplace/listings/",payload,format="multipart").status_code==403
    assert auth(expert).post("/api/marketplace/listings/",payload,format="multipart").status_code==403

def test_admin_approval_rejection_visibility_and_my_listings():
    farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); admin=user("admin@example.com","ADMIN"); pending=listing(farmer); rejected=listing(farmer,title="Rejected")
    assert auth(farmer).post(f"/api/admin/listings/{pending.public_id}/approve/").status_code==403
    approved=auth(admin).post(f"/api/admin/listings/{pending.public_id}/approve/"); assert approved.status_code==200; pending.refresh_from_db(); assert pending.status=="ACTIVE" and pending.approved_by==admin and pending.approved_at
    assert auth(admin).post(f"/api/admin/listings/{rejected.public_id}/reject/",{"rejection_reason":"x"*2001}).status_code==400
    denied=auth(admin).post(f"/api/admin/listings/{rejected.public_id}/reject/",{"rejection_reason":"Incomplete details"}); assert denied.status_code==200; rejected.refresh_from_db(); assert rejected.status=="REJECTED" and rejected.rejection_reason=="Incomplete details"
    public=auth(buyer).get("/api/marketplace/listings/").data["results"]; assert [x["public_id"] for x in public]==[str(pending.public_id)]
    mine=auth(farmer).get("/api/marketplace/my-listings/").data["results"]; assert {x["status"] for x in mine}=={"ACTIVE","REJECTED"}

def test_listing_ownership_filters_material_reapproval_and_deactivation():
    one=user("one@example.com","FARMER"); two=user("two@example.com","FARMER"); first=listing(one,"ACTIVE",price=100,city="Lahore"); listing(two,"ACTIVE",price=300,city="Multan"); c=auth(one)
    assert c.patch(f"/api/marketplace/listings/{listing(two,'PENDING_APPROVAL').public_id}/",{"title":"stolen"}).status_code==404
    filtered=c.get("/api/marketplace/listings/?category=CROP&city=Lahore&min_price=50&max_price=150&search=Fresh&ordering=price"); assert len(filtered.data["results"])==1
    changed=c.patch(f"/api/marketplace/listings/{first.public_id}/",{"price":"110"}); assert changed.status_code==200 and changed.data["status"]=="PENDING_APPROVAL"; first.refresh_from_db(); assert first.approved_by is None
    assert c.post(f"/api/marketplace/listings/{first.public_id}/deactivate/").status_code==200; first.refresh_from_db(); assert first.status=="INACTIVE"

def test_order_reservation_snapshots_visibility_and_sold_state():
    farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); stranger=user("stranger@example.com","BUYER"); expert=user("expert@example.com","EXPERT"); pending=listing(farmer); active=listing(farmer,"ACTIVE",quantity=2,price=125)
    assert place(buyer,pending).status_code==400 and place(buyer,active,"0").status_code==400 and place(buyer,active,"3").status_code==400
    invalid_phone=auth(buyer).post("/api/orders/",{"listing":str(active.public_id),"quantity":"1","contact_phone":"123"}); assert invalid_phone.status_code==400
    result=auth(buyer).post("/api/orders/",{"listing":str(active.public_id),"quantity":"2","buyer":str(stranger.public_id),"seller":str(stranger.public_id),"unit_price":"1","total_amount":"1","contact_phone":"0300 1234567"}); assert result.status_code==201
    order=Order.objects.get(public_id=result.data["public_id"]); active.refresh_from_db(); assert order.buyer==buyer and order.seller==farmer and order.unit_price==Decimal("125") and order.total_amount==Decimal("250") and order.contact_phone=="+923001234567" and active.quantity==0 and active.status=="SOLD"
    active.price=999; active.save(); order.refresh_from_db(); assert order.unit_price==125
    assert auth(stranger).get(f"/api/orders/{order.public_id}/").status_code==404 and auth(expert).get("/api/orders/").status_code==403

def test_order_state_machine_and_cancellation_restores_once():
    farmer=user("farmer@example.com","FARMER"); other=user("other@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); item=listing(farmer,"ACTIVE",quantity=5); order=Order.objects.get(public_id=place(buyer,item,"2").data["public_id"])
    assert auth(buyer).post(f"/api/orders/{order.public_id}/confirm/").status_code==403 and auth(other).post(f"/api/orders/{order.public_id}/confirm/").status_code==404
    assert auth(farmer).post(f"/api/orders/{order.public_id}/confirm/").data["status"]=="CONFIRMED"
    assert auth(farmer).post(f"/api/orders/{order.public_id}/dispatch/").data["status"]=="DISPATCHED"
    assert auth(buyer).post(f"/api/orders/{order.public_id}/deliver/").status_code==403
    assert auth(farmer).post(f"/api/orders/{order.public_id}/deliver/").data["status"]=="DELIVERED"
    assert auth(farmer).post(f"/api/orders/{order.public_id}/confirm/").status_code==400
    second=Order.objects.get(public_id=place(buyer,item,"1").data["public_id"]); item.refresh_from_db(); before=item.quantity
    assert auth(buyer).post(f"/api/orders/{second.public_id}/cancel/").status_code==200; item.refresh_from_db(); assert item.quantity==before+1
    assert auth(buyer).post(f"/api/orders/{second.public_id}/cancel/").status_code in (400,403); item.refresh_from_db(); assert item.quantity==before+1

def test_deterministic_payment_success_receipt_and_single_settlement(development_payment_settings):
    farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); other=user("other@example.com","BUYER"); order=Order.objects.get(public_id=place(buyer,listing(farmer,"ACTIVE"),"2").data["public_id"])
    assert auth(other).post("/api/payments/initiate/",{"order":str(order.public_id),"test_scenario":"SUCCESS","amount":"1"}).status_code==400
    result=auth(buyer).post("/api/payments/initiate/",{"order":str(order.public_id),"test_scenario":"SUCCESS","amount":"1"}); assert result.status_code==201; tx=PaymentTransaction.objects.get(public_id=result.data["transaction"]["public_id"]); order.refresh_from_db()
    assert tx.status=="SUCCESS" and tx.amount==order.total_amount and tx.currency=="PKR" and tx.completed_at and order.payment_status=="PAID"
    assert auth(buyer).post("/api/payments/initiate/",{"order":str(order.public_id),"test_scenario":"SUCCESS"}).status_code==400
    receipt=auth(buyer).get(f"/api/payments/{tx.public_id}/"); assert receipt.status_code==200 and "amount" in receipt.data and "card_number" not in receipt.data
    assert auth(other).get(f"/api/payments/{tx.public_id}/").status_code==404
    callback=APIClient().post("/api/payments/callback/mock/",{"reference":tx.provider_reference,"test_scenario":"SUCCESS"}); assert callback.status_code==200 and PaymentTransaction.objects.filter(order=order,status="SUCCESS").count()==1

def test_failed_payment_persists_and_retry_succeeds_without_cancelling_order(development_payment_settings):
    farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); order=Order.objects.get(public_id=place(buyer,listing(farmer,"ACTIVE"),"1").data["public_id"]); c=auth(buyer)
    failed=c.post("/api/payments/initiate/",{"order":str(order.public_id),"test_scenario":"FAILED"}); assert failed.status_code==201 and failed.data["transaction"]["status"]=="FAILED"
    order.refresh_from_db(); assert order.status=="PLACED" and order.payment_status=="UNPAID"
    success=c.post("/api/payments/initiate/",{"order":str(order.public_id),"test_scenario":"SUCCESS"}); assert success.status_code==201 and success.data["transaction"]["status"]=="SUCCESS" and order.payments.count()==2

def test_admin_payment_list_is_available_and_scoped_to_admins(development_payment_settings):
    farmer=user("farmer@example.com","FARMER"); buyer=user("buyer@example.com","BUYER"); admin=user("admin@example.com","ADMIN"); super_admin=user("super@example.com","SUPER_ADMIN")
    order=Order.objects.get(public_id=place(buyer,listing(farmer,"ACTIVE"),"1").data["public_id"])
    assert auth(buyer).post("/api/payments/initiate/",{"order":str(order.public_id)}).status_code==201
    assert auth(buyer).get("/api/payments/").status_code==403
    assert auth(admin).get("/api/payments/").data["count"]==1
    assert auth(super_admin).get("/api/payments/").data["count"]==1
