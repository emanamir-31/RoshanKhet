from django.contrib import admin
from .models import Commodity,MarketPrice,MandiMarket,MandiSyncState
@admin.register(Commodity)
class CommodityAdmin(admin.ModelAdmin): list_display=("name","slug","category","unit","is_active"); search_fields=("name","slug"); list_filter=("category","is_active")
@admin.register(MandiMarket)
class MarketAdmin(admin.ModelAdmin): list_display=("name","city","district","province","external_id","is_active"); search_fields=("name","city","external_id"); list_filter=("province","is_active")
@admin.register(MarketPrice)
class PriceAdmin(admin.ModelAdmin): list_display=("commodity","market","average_price","unit","price_date","source"); search_fields=("commodity__name","market__name","market__city"); list_filter=("province","source","price_date"); readonly_fields=("public_id","fetched_at","created_at","updated_at")
@admin.register(MandiSyncState)
class MandiSyncStateAdmin(admin.ModelAdmin):
    list_display=("provider","commodity","oldest_source_date","last_backfilled_date","last_successful_sync","last_error"); readonly_fields=("provider","commodity","oldest_source_date","last_backfilled_date","last_successful_sync","last_error","updated_at")
