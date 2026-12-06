import pytest
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.marketplace.models import Listing
from apps.orders.models import Order
from apps.payments.models import PaymentTransaction

pytestmark = pytest.mark.django_db


@pytest.fixture
def payment_order(settings):
    settings.DEBUG = True
    settings.ALLOW_MOCK_PROVIDERS = True
    settings.PAYMENT_PROVIDER = "mock"
    seller = User.objects.create_user(email="method-seller@example.com", role="FARMER")
    buyer = User.objects.create_user(email="method-buyer@example.com", role="BUYER")
    item = Listing.objects.create(seller=seller, title="Wheat", category="CROP", crop_type="Wheat", price=100, quantity=10, quantity_unit="kg", city="Lahore", district="Lahore", province="Punjab", status="ACTIVE")
    order = Order.objects.create(buyer=buyer, seller=seller, listing=item, quantity=1, unit_price=100, total_amount=100)
    client = APIClient()
    client.force_authenticate(buyer)
    return client, order


def test_named_methods_are_sandbox_and_unavailable_until_onboarded(payment_order):
    client, _ = payment_order
    response = client.get("/api/payments/methods/")
    assert response.status_code == 200
    methods = {row["id"]: row for row in response.data["methods"]}
    assert methods["cod"]["available"] is True
    for method in ("easypaisa", "payfast"):
        assert methods[method]["environment"] == "sandbox"
        assert methods[method]["available"] is False
        assert methods[method]["setup_status"] == "merchant_onboarding_required"


@pytest.mark.parametrize("method", ["easypaisa", "payfast"])
def test_named_gateway_never_uses_development_mock(payment_order, method):
    client, order = payment_order
    response = client.post("/api/payments/initiate/", {"order": str(order.public_id), "payment_method": method})
    assert response.status_code == 503
    assert response.data["error"]["code"] == "payment_gateway_unavailable"
    assert not PaymentTransaction.objects.exists()
    order.refresh_from_db()
    assert order.payment_status == "UNPAID"


@pytest.mark.parametrize("method", ["easypaisa", "payfast"])
def test_named_gateway_cannot_accept_a_mock_success_scenario(payment_order, method):
    client, order = payment_order
    response = client.post("/api/payments/initiate/", {"order": str(order.public_id), "payment_method": method, "test_scenario": "SUCCESS"})
    assert response.status_code == 400
    assert not PaymentTransaction.objects.exists()


@pytest.mark.parametrize("method", ["wallet", "bank", "unknown", "mock"])
def test_unknown_or_legacy_method_cannot_silently_select_mock(payment_order, method):
    client, order = payment_order
    response = client.post("/api/payments/initiate/", {"order": str(order.public_id), "payment_method": method})
    assert response.status_code == 400
    assert not PaymentTransaction.objects.exists()


def test_production_cannot_settle_a_mock_payment(payment_order, settings):
    client, order = payment_order
    settings.DEBUG = False
    settings.ALLOW_MOCK_PROVIDERS = False
    response = client.post("/api/payments/initiate/", {"order": str(order.public_id)})
    assert response.status_code == 503
    assert not PaymentTransaction.objects.exists()


def test_production_callback_cannot_settle_old_mock_transaction(payment_order, settings):
    _, order = payment_order
    tx = PaymentTransaction.objects.create(order=order, payer=order.buyer, amount=100, provider="mock", provider_reference="mock-pending-test", status="PROCESSING")
    settings.DEBUG = False
    settings.ALLOW_MOCK_PROVIDERS = False
    response = APIClient().post("/api/payments/callback/mock/", {"reference": tx.provider_reference, "success": True})
    assert response.status_code == 503
    tx.refresh_from_db()
    order.refresh_from_db()
    assert tx.status == "PROCESSING" and order.payment_status == "UNPAID"


@pytest.mark.parametrize("method", ["easypaisa", "payfast"])
def test_unverified_provider_callback_cannot_claim_success(payment_order, method):
    _, order = payment_order
    response = APIClient().post(f"/api/payments/callback/{method}/", {"reference": "unverified", "success": True})
    assert response.status_code == 400
    order.refresh_from_db()
    assert order.payment_status == "UNPAID"
