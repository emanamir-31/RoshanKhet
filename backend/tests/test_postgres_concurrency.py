from concurrent.futures import ThreadPoolExecutor
from decimal import Decimal
from threading import Barrier

import pytest
from django.db import close_old_connections, connection
from rest_framework.exceptions import APIException

from apps.accounts.models import User
from apps.inventory.models import InventoryItem, InventoryTransaction
from apps.inventory.services import mutate
from apps.marketplace.models import Listing
from apps.orders.models import Order
from apps.orders.services import place_order, transition
from apps.payments.models import PaymentTransaction
from apps.payments.services.payments import initiate


pytestmark = [pytest.mark.django_db(transaction=True), pytest.mark.postgresql]


@pytest.fixture(autouse=True)
def require_postgresql():
    if connection.vendor != "postgresql":
        pytest.skip("Requires PostgreSQL row-lock and transaction semantics.")


def run_concurrently(*functions):
    barrier = Barrier(len(functions))

    def invoke(function):
        close_old_connections()
        barrier.wait(timeout=10)
        try:
            return ("ok", function())
        except APIException as exc:
            return ("rejected", exc.status_code)
        finally:
            close_old_connections()

    with ThreadPoolExecutor(max_workers=len(functions)) as executor:
        return [future.result(timeout=20) for future in [executor.submit(invoke, fn) for fn in functions]]


def make_user(email, role):
    return User.objects.create_user(email=email, full_name=email, role=role)


def make_listing(seller, quantity=1):
    return Listing.objects.create(seller=seller,title="Wheat",category="CROP",price=100,quantity=quantity,quantity_unit="kg",city="Lahore",district="Lahore",province="Punjab",status=Listing.Status.ACTIVE)


def test_simultaneous_orders_never_oversell():
    seller=make_user("seller@example.com","FARMER"); first=make_user("one@example.com","BUYER"); second=make_user("two@example.com","BUYER"); listing=make_listing(seller,1)
    results=run_concurrently(lambda: place_order(buyer=first,listing=listing,quantity=1),lambda: place_order(buyer=second,listing=listing,quantity=1))
    listing.refresh_from_db()
    assert [state for state,_ in results].count("ok")==1
    assert Order.objects.count()==1 and listing.quantity==0 and listing.status==Listing.Status.SOLD


def test_concurrent_cancellation_restores_reservation_once():
    seller=make_user("seller@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); listing=make_listing(seller,1); order=place_order(buyer=buyer,listing=listing,quantity=1)
    results=run_concurrently(lambda: transition(order,buyer,"cancel"),lambda: transition(order,buyer,"cancel"))
    order.refresh_from_db(); listing.refresh_from_db()
    assert [state for state,_ in results].count("ok")==1
    assert order.reservation_restored and listing.quantity==1


def test_concurrent_stock_out_never_goes_negative_and_history_matches():
    owner=make_user("farmer@example.com","FARMER"); item=InventoryItem.objects.create(owner=owner,item_type="SEED",name="Seed",quantity=5,unit="kg")
    results=run_concurrently(lambda: mutate(item,"STOCK_OUT",Decimal("4")),lambda: mutate(item,"STOCK_OUT",Decimal("4")))
    item.refresh_from_db()
    assert [state for state,_ in results].count("ok")==1
    assert item.quantity==1 and InventoryTransaction.objects.filter(inventory_item=item).count()==1


def test_concurrent_payment_initiation_allows_one_success(development_payment_settings):
    seller=make_user("seller@example.com","FARMER"); buyer=make_user("buyer@example.com","BUYER"); listing=make_listing(seller,2); order=Order.objects.create(buyer=buyer,seller=seller,listing=listing,quantity=1,unit_price=100,total_amount=100)
    results=run_concurrently(lambda: initiate(order,buyer,"SUCCESS"),lambda: initiate(order,buyer,"SUCCESS"))
    order.refresh_from_db()
    assert [state for state,_ in results].count("ok")==1
    assert order.payment_status==Order.PaymentStatus.PAID
    assert PaymentTransaction.objects.filter(order=order,status=PaymentTransaction.Status.SUCCESS).count()==1
