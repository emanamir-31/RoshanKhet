from django.contrib import admin
from .models import Order
@admin.register(Order)
class OrderAdmin(admin.ModelAdmin): list_display=("public_id","buyer","seller","total_amount","status","payment_status","placed_at"); list_filter=("status","payment_status"); search_fields=("buyer__email","seller__email","listing__title"); readonly_fields=("public_id","buyer","seller","listing","quantity","unit_price","total_amount","reservation_restored","cancelled_at","placed_at","updated_at")
