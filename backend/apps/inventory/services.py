from decimal import Decimal
from django.db import transaction
from rest_framework.exceptions import ValidationError
from apps.notifications.services import NotificationService
from .models import InventoryItem,InventoryTransaction

def _low_stock(item,previous):
    threshold=item.low_stock_threshold
    if threshold is None:
        if item.low_stock_notified:
            item.low_stock_notified = False
            item.save(update_fields=("low_stock_notified",))
        return
    is_low=item.quantity<=threshold
    if is_low and not item.low_stock_notified:
        NotificationService().create_notification(item.owner,"INVENTORY","Low stock",f"{item.name} is at or below its low-stock threshold.",{"item":str(item.public_id),"quantity":str(item.quantity),"threshold":str(threshold)})
        item.low_stock_notified=True; item.save(update_fields=("low_stock_notified",))
    elif not is_low and item.low_stock_notified:
        item.low_stock_notified=False; item.save(update_fields=("low_stock_notified",))

@transaction.atomic
def create_item(*,owner,initial_quantity=Decimal("0"),**data):
    if initial_quantity<0: raise ValidationError({"initial_quantity":"Cannot be negative."})
    item=InventoryItem.objects.create(owner=owner,quantity=initial_quantity,**data)
    if initial_quantity>0: InventoryTransaction.objects.create(inventory_item=item,transaction_type="STOCK_IN",quantity=initial_quantity,previous_quantity=0,resulting_quantity=initial_quantity,notes="Initial stock")
    _low_stock(item,None); return item

@transaction.atomic
def update_item(item, **data):
    item = InventoryItem.objects.select_for_update().get(pk=item.pk)
    data.pop("initial_quantity", None)
    for field, value in data.items():
        setattr(item, field, value)
    item.save()
    _low_stock(item, item.quantity)
    return item


@transaction.atomic
def mutate(item,transaction_type,quantity,reference="",notes=""):
    item=InventoryItem.objects.select_for_update().get(pk=item.pk); quantity=Decimal(quantity); previous=item.quantity
    if quantity<0: raise ValidationError({"quantity":"Cannot be negative."})
    if transaction_type in ("STOCK_IN","HARVEST"): resulting=previous+quantity
    elif transaction_type in ("STOCK_OUT","SALE"):
        if quantity<=0: raise ValidationError({"quantity":"Must be greater than zero."})
        if quantity>previous: raise ValidationError({"quantity":"Insufficient stock."})
        resulting=previous-quantity
    elif transaction_type=="ADJUSTMENT": resulting=quantity
    else: raise ValidationError({"transaction_type":"Unsupported inventory transaction."})
    item.quantity=resulting; item.save(update_fields=("quantity","updated_at"))
    entry=InventoryTransaction.objects.create(inventory_item=item,transaction_type=transaction_type,quantity=quantity,previous_quantity=previous,resulting_quantity=resulting,reference=reference,notes=notes)
    _low_stock(item,previous); return entry
