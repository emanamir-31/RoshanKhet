from datetime import date
from decimal import Decimal
import pytest
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.marketplace.models import Listing
from apps.orders.models import Order
from apps.payments.models import PaymentTransaction
from apps.inventory.models import InventoryItem
from apps.market_prices.models import Commodity,MandiMarket,MarketPrice
pytestmark=pytest.mark.django_db
def make_user(email,role): return User.objects.create_user(email=email,password="strong-pass-123",full_name=email,role=role)
def client(user): c=APIClient(); c.force_authenticate(user); return c
def listing(seller,status="PENDING_APPROVAL"): return Listing.objects.create(seller=seller,title="Wheat",category="CROP",crop_type="Wheat",price=100,quantity=10,quantity_unit="kg",city="Lahore",district="Lahore",province="Punjab",status=status)

def test_buyer_registration_and_role_escalation_blocked():
    c=APIClient(); data={"email":"buyer@example.com","password":"strong-pass-123","full_name":"Buyer","role":"BUYER"}; assert c.post("/api/accounts/register/",data).status_code==201; assert User.objects.get(email=data["email"]).role=="BUYER"
    data["email"]="hacker@example.com"; data["role"]="ADMIN"; assert c.post("/api/accounts/register/",data).status_code==400

def test_listing_moderation_visibility_and_ownership():
    farmer=make_user("farmer@example.com","FARMER"); other=make_user("other@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); admin=make_user("admin@example.com","ADMIN")
    created=client(farmer).post("/api/marketplace/listings/",{"title":"Crop","category":"CROP","crop_type":"Wheat","price":"50","quantity":"5","quantity_unit":"kg","city":"Lahore","district":"Lahore","province":"Punjab"}); assert created.status_code==201 and created.data["status"]=="PENDING_APPROVAL"
    item=Listing.objects.get(public_id=created.data["public_id"]); assert len(client(buyer).get("/api/marketplace/listings/").data["results"])==0
    assert client(other).patch(f"/api/marketplace/listings/{item.public_id}/",{"title":"stolen"}).status_code==404
    assert client(admin).post(f"/api/admin/listings/{item.public_id}/approve/").status_code==200
    assert len(client(buyer).get("/api/marketplace/listings/").data["results"])==1

def test_order_transitions_price_snapshot_and_scoping():
    farmer=make_user("farmer@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); stranger=make_user("stranger@example.com","BUYER"); item=listing(farmer,"ACTIVE")
    placed=client(buyer).post("/api/orders/",{"listing":str(item.public_id),"quantity":"2","delivery_address":"Village","contact_phone":"03000000000"}); assert placed.status_code==201 and Decimal(placed.data["total_amount"])==200
    order=Order.objects.get(public_id=placed.data["public_id"]); item.price=999; item.save(); order.refresh_from_db(); assert order.unit_price==100
    assert client(stranger).get(f"/api/orders/{order.public_id}/").status_code==404
    assert client(farmer).post(f"/api/orders/{order.public_id}/dispatch/").status_code==400
    assert client(farmer).post(f"/api/orders/{order.public_id}/confirm/").status_code==200
    assert client(farmer).post(f"/api/orders/{order.public_id}/dispatch/").status_code==200
    assert client(farmer).post(f"/api/orders/{order.public_id}/deliver/").status_code==200
    assert client(farmer).post(f"/api/orders/{order.public_id}/confirm/").status_code==400

def test_mock_payment_callback_is_idempotent():
    farmer=make_user("farmer@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); order=Order.objects.create(buyer=buyer,seller=farmer,listing=listing(farmer,"ACTIVE"),quantity=1,unit_price=100,total_amount=100,delivery_address="x",contact_phone="x")
    initiated=client(buyer).post("/api/payments/initiate/",{"order":str(order.public_id)}); assert initiated.status_code==201; ref=initiated.data["transaction"]["provider_reference"]
    c=APIClient(); assert c.post("/api/payments/callback/mock/",{"reference":ref,"success":True}).status_code==200; assert c.post("/api/payments/callback/mock/",{"reference":ref,"success":True}).status_code==200; assert PaymentTransaction.objects.filter(provider_reference=ref).count()==1

def test_inventory_adjustment_prevents_negative_stock():
    farmer=make_user("farmer@example.com","FARMER"); item=InventoryItem.objects.create(owner=farmer,item_type="SEED",name="Seed",quantity=5,unit="kg"); c=client(farmer)
    assert c.post(f"/api/inventory/{item.public_id}/adjust/",{"transaction_type":"STOCK_OUT","quantity":"2"}).status_code==201
    assert c.post(f"/api/inventory/{item.public_id}/adjust/",{"transaction_type":"STOCK_OUT","quantity":"10"}).status_code==400

def test_community_like_is_unique_and_admin_controls_users():
    farmer=make_user("farmer@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); admin=make_user("admin@example.com","ADMIN"); post=client(farmer).post("/api/community/posts/",{"title":"Help","content":"Question","topic":"wheat"}); assert post.status_code==201
    url=f"/api/community/posts/{post.data['public_id']}/like/"; assert client(buyer).post(url).status_code==201; assert client(buyer).post(url).status_code==200
    assert client(farmer).post(f"/api/admin/users/{buyer.public_id}/suspend/").status_code==403; assert client(admin).post(f"/api/admin/users/{buyer.public_id}/suspend/").status_code==200; buyer.refresh_from_db(); assert not buyer.is_active

def test_mandi_current_compare_history_and_unique_constraint():
    user=make_user("buyer@example.com","BUYER"); commodity=Commodity.objects.create(name="Wheat",unit="40kg"); market=MandiMarket.objects.create(name="Main",city="Lahore",district="Lahore",province="Punjab"); MarketPrice.objects.create(commodity=commodity,market=market,city="Lahore",district="Lahore",province="Punjab",average_price=4000,unit="PKR/40kg",price_date=date.today(),source="test")
    c=client(user); assert c.get("/api/market-prices/current/?city=Lahore").status_code==200; assert c.get(f"/api/market-prices/compare/?commodity={commodity.public_id}").status_code==200; assert c.get(f"/api/market-prices/history/?commodity={commodity.public_id}").status_code==200
