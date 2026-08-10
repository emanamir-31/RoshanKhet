from django.contrib import admin
from .models import InventoryItem,InventoryTransaction
@admin.register(InventoryItem)
class InventoryAdmin(admin.ModelAdmin): list_display=("name","owner","item_type","quantity","unit","low_stock_threshold","updated_at"); list_filter=("item_type","low_stock_notified"); search_fields=("name","owner__email"); readonly_fields=("public_id","quantity","low_stock_notified","created_at","updated_at")
@admin.register(InventoryTransaction)
class InventoryTransactionAdmin(admin.ModelAdmin): list_display=("public_id","inventory_item","transaction_type","quantity","previous_quantity","resulting_quantity","created_at"); list_filter=("transaction_type",); search_fields=("inventory_item__name","inventory_item__owner__email","reference"); readonly_fields=("public_id","inventory_item","transaction_type","quantity","previous_quantity","resulting_quantity","reference","notes","created_at")
