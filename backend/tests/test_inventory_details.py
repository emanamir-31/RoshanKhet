import pytest
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.inventory.models import InventoryItem
from apps.notifications.models import Notification

pytestmark = pytest.mark.django_db


def setup_item():
    user = User.objects.create_user(email="inventory@example.com", full_name="Farmer", role="FARMER")
    client = APIClient()
    client.force_authenticate(user)
    item = InventoryItem.objects.create(owner=user, name="Wheat", item_type="SEED", quantity=100, unit="bags")
    return client, item, f"/api/inventory/{item.public_id}/"


def test_edit_threshold_evaluates_low_stock_and_can_be_cleared():
    client, item, url = setup_item()
    result = client.patch(url, {"name": "Wheat seeds", "storage_location": "Shed", "low_stock_threshold": "110"})
    assert result.status_code == 200
    item.refresh_from_db()
    assert item.quantity == 100 and item.name == "Wheat seeds" and item.storage_location == "Shed"
    assert item.low_stock_notified and Notification.objects.filter(user=item.owner, type="INVENTORY").count() == 1
    client.patch(url, {"storage_location": "Barn"})
    assert Notification.objects.filter(user=item.owner, type="INVENTORY").count() == 1
    assert client.patch(url, {"low_stock_threshold": None}, format="json").status_code == 200
    item.refresh_from_db()
    assert item.low_stock_threshold is None and not item.low_stock_notified
    client.patch(url, {"low_stock_threshold": "120"})
    assert Notification.objects.filter(user=item.owner, type="INVENTORY").count() == 2


def test_edit_cannot_bypass_stock_ledger_or_ownership():
    client, item, url = setup_item()
    assert client.patch(url, {"quantity": "999", "initial_quantity": "888"}).status_code == 200
    item.refresh_from_db()
    assert item.quantity == 100 and item.transactions.count() == 0
    other = User.objects.create_user(email="other-inventory@example.com", full_name="Other", role="FARMER")
    client.force_authenticate(other)
    assert client.patch(url, {"name": "Changed"}).status_code == 404
    assert client.get(url + "transactions/").status_code == 404


def test_stock_movements_update_quantity_and_history_without_overdraft():
    client, item, url = setup_item()
    assert client.post(url + "stock-in/", {"quantity": "20.50", "reference": "Delivery"}).status_code == 201
    assert client.post(url + "stock-out/", {"quantity": "30.25", "notes": "Sowing"}).status_code == 201
    assert client.post(url + "stock-out/", {"quantity": "100"}).status_code == 400
    assert client.post(url + "stock-out/", {"quantity": "0"}).status_code == 400
    item.refresh_from_db()
    assert str(item.quantity) == "90.25"
    history = client.get(url + "transactions/").data
    assert len(history) == 2 and history[0]["resulting_quantity"] == "90.25"
