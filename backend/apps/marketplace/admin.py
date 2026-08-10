from django.contrib import admin
from .models import Listing,ListingImage
@admin.register(Listing)
class ListingAdmin(admin.ModelAdmin): list_display=("title","seller","category","price","quantity","status","approved_by","approved_at","created_at"); list_filter=("category","status","province"); search_fields=("title","seller__email","city"); readonly_fields=("public_id","seller","approved_by","approved_at","created_at","updated_at")
@admin.register(ListingImage)
class ListingImageAdmin(admin.ModelAdmin): list_display=("public_id","listing","sort_order","created_at"); readonly_fields=("public_id","created_at")
