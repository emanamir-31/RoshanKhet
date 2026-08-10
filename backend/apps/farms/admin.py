from django.contrib import admin
from .models import Farm
@admin.register(Farm)
class FarmAdmin(admin.ModelAdmin): list_display=("name","owner","area","area_unit","district","province"); search_fields=("name","owner__email","district"); list_filter=("province","area_unit")
