import pytest
from rest_framework.test import APIClient
from apps.accounts.models import User
from apps.inventory.models import InventoryItem
from apps.marketplace.models import Listing
from apps.orders.models import Order

pytestmark = pytest.mark.django_db


def test_super_admin_can_manage_another_farmers_inventory():
    farmer = User.objects.create_user(email='farmer@example.com', full_name='Farmer', role='FARMER')
    admin = User.objects.create_user(email='admin@example.com', full_name='Admin', role='SUPER_ADMIN')
    item = InventoryItem.objects.create(owner=farmer, item_type='SEED', name='Wheat', quantity=100, unit='bags')
    client = APIClient(); client.force_authenticate(admin)
    response = client.patch(f'/api/inventory/{item.public_id}/', {'storage_location': 'Barn'})
    assert response.status_code == 200
    item.refresh_from_db()
    assert item.storage_location == 'Barn' and item.owner == farmer


def test_super_admin_can_confirm_an_order_as_admin():
    seller = User.objects.create_user(email='seller@example.com', full_name='Seller', role='FARMER')
    buyer = User.objects.create_user(email='buyer@example.com', full_name='Buyer', role='BUYER')
    admin = User.objects.create_user(email='super@example.com', full_name='Super', role='SUPER_ADMIN')
    listing = Listing.objects.create(seller=seller, title='Wheat', category='CROP', price=100, quantity=10,
        quantity_unit='kg', city='Lahore', district='Lahore', province='Punjab', status='ACTIVE')
    order = Order.objects.create(buyer=buyer, seller=seller, listing=listing, quantity=1, unit_price=100, total_amount=100)
    client = APIClient(); client.force_authenticate(admin)
    assert client.post(f'/api/orders/{order.public_id}/confirm/').status_code == 200
    order.refresh_from_db()
    assert order.status == 'CONFIRMED'
