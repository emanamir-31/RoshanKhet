from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError
from .mock_provider import DeterministicMockPaymentProvider
from ..models import PaymentTransaction
from apps.notifications.services import NotificationService
from .methods import require_payment_provider

@transaction.atomic
def _settle(transaction_id,status,failure_reason=""):
    tx=PaymentTransaction.objects.select_for_update().select_related("order").get(pk=transaction_id)
    if tx.status in (PaymentTransaction.Status.SUCCESS,PaymentTransaction.Status.FAILED,PaymentTransaction.Status.CANCELLED): return tx
    order=type(tx.order).objects.select_for_update().get(pk=tx.order_id)
    if status==PaymentTransaction.Status.SUCCESS:
        if PaymentTransaction.objects.filter(order=order,status=PaymentTransaction.Status.SUCCESS).exclude(pk=tx.pk).exists():
            tx.status=PaymentTransaction.Status.FAILED; tx.failure_reason="Order already has a successful payment."
        else:
            tx.status=PaymentTransaction.Status.SUCCESS; tx.failure_reason=""; order.payment_status=order.PaymentStatus.PAID; order.save(update_fields=("payment_status","updated_at"))
    else: tx.status=PaymentTransaction.Status.FAILED; tx.failure_reason=failure_reason or "Payment failed."
    tx.completed_at=timezone.now(); tx.save(update_fields=("status","failure_reason","completed_at","updated_at"))
    title="Payment successful" if tx.status==PaymentTransaction.Status.SUCCESS else "Payment failed"; body=f"Payment for order {order.public_id} is {tx.status.lower()}."
    NotificationService().create_notification(tx.payer,"PAYMENT",title,body,{"payment":str(tx.public_id),"order":str(order.public_id),"status":tx.status})
    return tx

@transaction.atomic
def initiate(order,payer,test_scenario=None,payment_method=None):
    order=type(order).objects.select_for_update().get(pk=order.pk)
    if order.buyer_id!=payer.id: raise ValidationError({"order":"Only the order buyer may initiate payment."})
    if order.status==order.Status.CANCELLED: raise ValidationError({"order":"Cancelled orders cannot be paid."})
    if order.payment_status==order.PaymentStatus.PAID or order.payments.filter(status="SUCCESS").exists(): raise ValidationError({"order":"This order is already paid."})
    if payment_method is not None and test_scenario is not None:
        raise ValidationError({"test_scenario":"Development scenarios cannot be used with a named payment gateway."})
    require_payment_provider(payment_method)
    test_scenario=test_scenario or "SUCCESS"
    provider=DeterministicMockPaymentProvider(); tx=PaymentTransaction(order=order,payer=payer,amount=order.total_amount,currency="PKR",provider=provider.name,status="PROCESSING"); tx.provider_reference=f"mock-{tx.public_id}"; tx.save()
    try: result=provider.initiate_payment(tx,test_scenario)
    except ValueError as exc: raise ValidationError({"test_scenario":str(exc)})
    tx.provider_metadata={key:value for key,value in result.items() if key in ("mock","status")}; tx.save(update_fields=("provider_metadata","updated_at"))
    return _settle(tx.pk,result["status"],result.get("failure_reason","")),result

@transaction.atomic
def callback(payload,headers,provider_name="mock"):
    if provider_name!="mock": raise ValidationError({"provider":"Payment provider is not configured."})
    require_payment_provider()
    result=DeterministicMockPaymentProvider().verify_callback(payload,headers)
    if not result["valid"] or not result["reference"]: raise ValidationError({"detail":"Invalid mock callback."})
    try: tx=PaymentTransaction.objects.get(provider_reference=result["reference"],provider="mock")
    except PaymentTransaction.DoesNotExist: raise ValidationError({"reference":"Payment transaction not found."})
    return _settle(tx.pk,result["status"],result.get("failure_reason",""))
