from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError,PermissionDenied
from apps.marketplace.models import Listing
from .models import Order
from apps.notifications.services import NotificationService

@transaction.atomic
def place_order(*,buyer,listing,quantity,delivery_address="",contact_phone=""):
    listing=Listing.objects.select_for_update().select_related("seller").get(pk=listing.pk)
    if not buyer.is_active: raise ValidationError({"buyer":"Buyer account is inactive."})
    if not listing.seller.is_active: raise ValidationError({"listing":"The seller account is inactive."})
    if listing.status!=Listing.Status.ACTIVE: raise ValidationError({"listing":"Listing is not available."})
    if listing.seller_id==buyer.id: raise ValidationError({"listing":"You cannot order your own listing."})
    if quantity<=0: raise ValidationError({"quantity":"Quantity must be greater than zero."})
    if quantity>listing.quantity: raise ValidationError({"quantity":"Requested quantity exceeds availability."})
    order=Order.objects.create(buyer=buyer,seller=listing.seller,listing=listing,quantity=quantity,unit_price=listing.price,total_amount=quantity*listing.price,delivery_address=delivery_address,contact_phone=contact_phone)
    listing.quantity-=quantity
    if listing.quantity==0: listing.status=Listing.Status.SOLD
    listing.save(update_fields=("quantity","status","updated_at"))
    NotificationService().create_notification(listing.seller,"ORDER","New order",f"A buyer placed an order for {listing.title}.",{"order":str(order.public_id)})
    return order

def _authorized(order,user,action):
    if user.role in ("ADMIN", "SUPER_ADMIN"): return True
    if action in ("confirm","dispatch"): return user.id==order.seller_id
    if action=="deliver": return user.id==order.seller_id
    if action=="cancel":
        if user.id==order.buyer_id: return order.status==Order.Status.PLACED
        if user.id==order.seller_id: return order.status in (Order.Status.PLACED,Order.Status.CONFIRMED)
    return False

@transaction.atomic
def transition(order,user,action):
    order=Order.objects.select_for_update().select_related("listing").get(pk=order.pk)
    if not _authorized(order,user,action): raise PermissionDenied("You cannot perform this order action.")
    expected={"confirm":Order.Status.PLACED,"dispatch":Order.Status.CONFIRMED,"deliver":Order.Status.DISPATCHED}
    if action=="cancel":
        if order.status not in (Order.Status.PLACED,Order.Status.CONFIRMED): raise ValidationError({"status":f"Cannot cancel an order in {order.status} status."})
        order.status=Order.Status.CANCELLED; order.cancelled_at=timezone.now()
        if not order.reservation_restored:
            listing=Listing.objects.select_for_update().get(pk=order.listing_id); listing.quantity+=order.quantity
            if listing.status==Listing.Status.SOLD and listing.quantity>0: listing.status=Listing.Status.ACTIVE
            listing.save(update_fields=("quantity","status","updated_at")); order.reservation_restored=True
    else:
        if order.status!=expected[action]: raise ValidationError({"status":f"Cannot {action} an order in {order.status} status."})
        order.status={"confirm":Order.Status.CONFIRMED,"dispatch":Order.Status.DISPATCHED,"deliver":Order.Status.DELIVERED}[action]
    order.save(update_fields=("status","cancelled_at","reservation_restored","updated_at"))
    service=NotificationService(); metadata={"order":str(order.public_id),"status":order.status}
    if action=="confirm": service.create_notification(order.buyer,"ORDER","Order confirmed","The seller confirmed your order.",metadata)
    elif action=="dispatch": service.create_notification(order.buyer,"ORDER","Order dispatched","Your order has been dispatched.",metadata)
    elif action=="deliver": service.create_notification(order.buyer,"ORDER","Order delivered","Your order was marked delivered.",metadata)
    elif action=="cancel":
        recipient=order.seller if user.id==order.buyer_id else order.buyer
        service.create_notification(recipient,"ORDER","Order cancelled","An order was cancelled.",metadata)
    return order
