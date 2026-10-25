from rest_framework import serializers
from apps.marketplace.models import Listing
from .models import Order
from .services import place_order
from common.validators import normalize_phone
class OrderSerializer(serializers.ModelSerializer):
    listing=serializers.SlugRelatedField(slug_field="public_id",queryset=Listing.objects.all()); buyer=serializers.UUIDField(source="buyer.public_id",read_only=True); seller=serializers.UUIDField(source="seller.public_id",read_only=True)
    class Meta: model=Order; fields=("public_id","buyer","seller","listing","quantity","unit_price","total_amount","status","payment_status","delivery_address","contact_phone","cancelled_at","placed_at","updated_at"); read_only_fields=("public_id","buyer","seller","unit_price","total_amount","status","payment_status","cancelled_at","placed_at","updated_at")
    def validate_quantity(self,value):
        if value<=0: raise serializers.ValidationError("Must be greater than zero.")
        return value
    def validate_contact_phone(self,value): return normalize_phone(value) or ""
    def validate(self,data):
        if "contact_phone" in data:
            data["contact_phone"] = normalize_phone(data["contact_phone"]) or ""
        return data
    def create(self,data): return place_order(buyer=self.context["request"].user,**data)
