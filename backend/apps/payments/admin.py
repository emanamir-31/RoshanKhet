from django.contrib import admin
from .models import PaymentTransaction
@admin.register(PaymentTransaction)
class PaymentAdmin(admin.ModelAdmin): list_display=("public_id","order","payer","amount","currency","provider","status","completed_at"); list_filter=("provider","status"); search_fields=("provider_reference","payer__email"); readonly_fields=("public_id","order","payer","amount","currency","provider","provider_reference","status","failure_reason","created_at","updated_at","completed_at")
