"""Payment capabilities exposed to checkout; named gateways never use a mock.

Easypaisa and Premier PayFast require merchant sandbox onboarding and a verified
adapter before they can be enabled. Credentials alone do not enable a method.
"""
from django.conf import settings
from rest_framework.exceptions import APIException, ValidationError


class PaymentGatewayUnavailable(APIException):
    status_code = 503
    default_code = "payment_gateway_unavailable"
    default_detail = "This payment method is not available yet. Please choose Cash on Delivery."


SANDBOX_METHODS = {"easypaisa": "Easypaisa", "payfast": "Bank Transfer (PayFast)"}


def payment_methods():
    return [
        {"id": "cod", "name": "Cash on Delivery", "available": True, "environment": "offline"},
        *[
            {"id": method, "name": name, "available": False,
             "environment": "sandbox", "setup_status": "merchant_onboarding_required"}
            for method, name in SANDBOX_METHODS.items()
        ],
    ]


def require_payment_provider(payment_method=None):
    if payment_method in SANDBOX_METHODS:
        raise PaymentGatewayUnavailable()
    if payment_method is not None:
        raise ValidationError({"payment_method": "Unsupported online payment method."})
    # Keep explicit development/test mock flows, but never let a production
    # deployment or named checkout method fall through to simulated settlement.
    if not (settings.DEBUG and settings.ALLOW_MOCK_PROVIDERS and settings.PAYMENT_PROVIDER == "mock"):
        raise PaymentGatewayUnavailable()
