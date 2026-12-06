from decimal import Decimal
import pytest
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.notifications.models import Notification,NotificationPreference,DeviceToken
from apps.notifications.services import NotificationService
from apps.notifications.services.providers.mock import DeterministicMockPushProvider
from apps.inventory.models import InventoryItem,InventoryTransaction
from apps.marketplace.models import Listing
from apps.orders.models import Order
pytestmark=pytest.mark.django_db
PASSWORD="Strong-pass-123"
def user(email,role="FARMER"): return User.objects.create_user(email=email,password=PASSWORD,full_name=email,role=role)
def auth(u): c=APIClient(); c.force_authenticate(u); return c
def listing(seller,quantity=20): return Listing.objects.create(seller=seller,title="Wheat",category="CROP",crop_type="Wheat",price=100,quantity=quantity,quantity_unit="kg",city="Lahore",district="Lahore",province="Punjab",status="ACTIVE")
def order(buyer,seller,item=None):
    item=item or listing(seller); result=auth(buyer).post("/api/orders/",{"listing":str(item.public_id),"quantity":"2"}); return Order.objects.get(public_id=result.data["public_id"])

def test_notification_scope_safe_patch_and_mark_all_read():
    one,two=user("one@example.com"),user("two@example.com"); first=Notification.objects.create(user=one,type="SYSTEM",title="Mine",body="Body",metadata={"safe":True}); Notification.objects.create(user=two,type="SYSTEM",title="Other",body="Body"); c=auth(one)
    listed=c.get("/api/notifications/"); assert len(listed.data["results"])==1 and listed.data["results"][0]["notification_type"]=="SYSTEM"
    assert c.get(f"/api/notifications/{first.public_id}/").status_code==200 and auth(two).get(f"/api/notifications/{first.public_id}/").status_code==404
    patched=c.patch(f"/api/notifications/{first.public_id}/",{"is_read":True,"title":"Hacked","body":"Hacked","metadata":{"x":1}},format="json"); first.refresh_from_db(); assert patched.status_code==200 and first.is_read and first.title=="Mine" and first.body=="Body" and first.metadata=={"safe":True}
    extra=Notification.objects.create(user=one,type="SYSTEM",title="Unread",body="x"); result=c.post("/api/notifications/mark-all-read/"); extra.refresh_from_db(); assert result.data["updated"]==1 and extra.is_read

def test_preferences_and_device_tokens_are_current_user_scoped():
    one,two=user("one@example.com"),user("two@example.com"); c=auth(one); pref=c.get("/api/notifications/preferences/"); assert pref.status_code==200 and pref.data["order_notifications"]
    changed=c.patch("/api/notifications/preferences/",{"order_notifications":False,"payment_notifications":False}); assert changed.status_code==200; assert not NotificationPreference.objects.get(user=one).order_notifications and not NotificationPreference.objects.filter(user=two).exists()
    registered=c.post("/api/notifications/devices/",{"token":"device-secret-token","platform":"ANDROID"}); assert registered.status_code==201 and "token" not in registered.data; device=DeviceToken.objects.get(user=one)
    assert auth(two).delete(f"/api/notifications/devices/{device.public_id}/").status_code==404
    assert c.delete(f"/api/notifications/devices/{device.public_id}/").status_code==204; device.refresh_from_db(); assert not device.is_active

def test_device_token_is_idempotent_and_transfers_to_latest_authenticated_user():
    one,two=user("one@example.com"),user("two@example.com"); first,second=auth(one),auth(two); payload={"token":"shared-device-token","platform":"ANDROID"}
    created=first.post("/api/notifications/devices/",payload); repeated=first.post("/api/notifications/devices/",payload)
    assert created.status_code==201 and repeated.status_code==201
    assert DeviceToken.objects.filter(token=payload["token"]).count()==1
    device=DeviceToken.objects.get(token=payload["token"]); assert device.user==one and device.is_active
    transferred=second.post("/api/notifications/devices/",payload); device.refresh_from_db()
    assert transferred.status_code==201 and device.user==two and device.is_active
    assert not one.push_devices.filter(token=payload["token"],is_active=True).exists()
    provider=DeterministicMockPushProvider()
    assert provider.send(one,"Title","Body",{})["device_count"]==0
    assert provider.send(two,"Title","Body",{})["device_count"]==1
    first.post("/api/notifications/devices/",payload); device.refresh_from_db()
    assert device.user==one and DeviceToken.objects.filter(token=payload["token"]).count()==1

def test_user_can_own_multiple_device_tokens():
    owner=user("farmer@example.com"); client=auth(owner)
    for token in ("device-a-token","device-b-token"):
        assert client.post("/api/notifications/devices/",{"token":token,"platform":"ANDROID"}).status_code==201
    assert set(owner.push_devices.filter(is_active=True).values_list("token",flat=True))=={"device-a-token","device-b-token"}

def test_mock_push_is_deterministic_and_failure_does_not_rollback_database_notification():
    owner=user("farmer@example.com"); DeviceToken.objects.create(user=owner,token="token",platform="ANDROID"); provider=DeterministicMockPushProvider()
    assert provider.send(owner,"Title","Body",{})==provider.send(owner,"Title","Body",{})=={"provider":"mock","delivered":True,"device_count":1,"mock":True}
    class FailingProvider:
        def send(self,*args,**kwargs): raise RuntimeError("push unavailable")
    item=NotificationService(FailingProvider()).create_notification(owner,"SYSTEM","Saved","Still saved",send_push=True); assert Notification.objects.filter(pk=item.pk).exists()

def test_order_transition_and_payment_notifications(development_payment_settings):
    farmer=user("farmer@example.com"); buyer=user("buyer@example.com","BUYER"); placed=order(buyer,farmer); assert Notification.objects.filter(user=farmer,type="ORDER",metadata__order=str(placed.public_id)).exists()
    c=auth(farmer); c.post(f"/api/orders/{placed.public_id}/confirm/"); assert Notification.objects.filter(user=buyer,type="ORDER",metadata__status="CONFIRMED").exists()
    c.post(f"/api/orders/{placed.public_id}/dispatch/"); assert Notification.objects.filter(user=buyer,type="ORDER",metadata__status="DISPATCHED").exists()
    c.post(f"/api/orders/{placed.public_id}/deliver/"); assert Notification.objects.filter(user=buyer,type="ORDER",metadata__status="DELIVERED").exists()
    failed_order=order(buyer,farmer); auth(buyer).post("/api/payments/initiate/",{"order":str(failed_order.public_id),"test_scenario":"FAILED"}); assert Notification.objects.filter(user=buyer,type="PAYMENT",metadata__status="FAILED").exists()
    auth(buyer).post("/api/payments/initiate/",{"order":str(failed_order.public_id),"test_scenario":"SUCCESS"}); assert Notification.objects.filter(user=buyer,type="PAYMENT",metadata__status="SUCCESS").exists()
    cancelled=order(buyer,farmer); auth(buyer).post(f"/api/orders/{cancelled.public_id}/cancel/"); assert Notification.objects.filter(user=farmer,type="ORDER",metadata__status="CANCELLED").exists()

def test_inventory_creation_ownership_and_quantity_patch_protection():
    farmer=user("farmer@example.com"); other=user("other@example.com"); buyer=user("buyer@example.com","BUYER"); payload={"item_type":"HARVESTED_WHEAT","name":"Stored Wheat","initial_quantity":"10","unit":"kg","low_stock_threshold":"3","storage_location":"Silo A","quality_notes":"Manual observation","owner":str(other.public_id)}
    created=auth(farmer).post("/api/inventory/",payload); assert created.status_code==201; item=InventoryItem.objects.get(public_id=created.data["public_id"]); assert item.owner==farmer and item.quantity==10 and item.transactions.count()==1
    assert auth(buyer).post("/api/inventory/",payload).status_code==403 and auth(other).get(f"/api/inventory/{item.public_id}/").status_code==404
    patched=auth(farmer).patch(f"/api/inventory/{item.public_id}/",{"quantity":"999","name":"Renamed"}); item.refresh_from_db(); assert patched.status_code==200 and item.quantity==10 and item.name=="Renamed"

def test_stock_actions_ledger_negative_prevention_and_low_stock_deduplication():
    farmer=user("farmer@example.com"); item=InventoryItem.objects.create(owner=farmer,item_type="SEED",name="Seed",quantity=10,unit="kg",low_stock_threshold=5); c=auth(farmer)
    incoming=c.post(f"/api/inventory/{item.public_id}/stock-in/",{"quantity":"2","reference":"delivery"}); assert incoming.status_code==201 and Decimal(incoming.data["previous_quantity"])==10 and Decimal(incoming.data["resulting_quantity"])==12
    outgoing=c.post(f"/api/inventory/{item.public_id}/stock-out/",{"quantity":"8"}); assert outgoing.status_code==201 and Decimal(outgoing.data["resulting_quantity"])==4; item.refresh_from_db(); assert item.quantity==4 and Notification.objects.filter(user=farmer,type="INVENTORY").count()==1
    assert c.post(f"/api/inventory/{item.public_id}/stock-out/",{"quantity":"1"}).status_code==201 and Notification.objects.filter(user=farmer,type="INVENTORY").count()==1
    assert c.post(f"/api/inventory/{item.public_id}/stock-out/",{"quantity":"99"}).status_code==400; item.refresh_from_db(); assert item.quantity==3
    adjusted=c.post(f"/api/inventory/{item.public_id}/adjust/",{"quantity":"7","notes":"Counted manually"}); assert adjusted.status_code==201 and Decimal(adjusted.data["resulting_quantity"])==7
    c.post(f"/api/inventory/{item.public_id}/stock-out/",{"quantity":"3"}); assert Notification.objects.filter(user=farmer,type="INVENTORY").count()==2
    tx=c.get(f"/api/inventory/{item.public_id}/transactions/"); assert len(tx.data)==5 and all("previous_quantity" in row and "resulting_quantity" in row for row in tx.data)

def test_inventory_reports_are_farmer_scoped():
    one,two=user("one@example.com"),user("two@example.com"); InventoryItem.objects.create(owner=one,item_type="SEED",name="Seed",quantity=4,unit="kg",low_stock_threshold=5); InventoryItem.objects.create(owner=one,item_type="FERTILIZER",name="DAP",quantity=8,unit="bag"); InventoryItem.objects.create(owner=two,item_type="HARVESTED_WHEAT",name="Other",quantity=100,unit="kg")
    report=auth(one).get("/api/inventory/reports/"); assert report.status_code==200 and report.data["total_inventory_items"]==2 and len(report.data["low_stock_items"])==1 and {row["item_type"] for row in report.data["by_type"]}=={"SEED","FERTILIZER"}
