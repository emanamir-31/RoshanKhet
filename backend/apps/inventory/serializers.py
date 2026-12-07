from rest_framework import serializers
from .models import InventoryItem,InventoryTransaction
from .services import create_item,update_item
class TransactionSerializer(serializers.ModelSerializer):
    class Meta: model=InventoryTransaction; fields=("public_id","transaction_type","quantity","previous_quantity","resulting_quantity","reference","notes","created_at"); read_only_fields=("public_id","previous_quantity","resulting_quantity","created_at")
class StockActionSerializer(serializers.Serializer):
    transaction_type=serializers.ChoiceField(choices=InventoryTransaction.Type,required=False,write_only=True); quantity=serializers.DecimalField(max_digits=14,decimal_places=2,min_value=0); reference=serializers.CharField(required=False,allow_blank=True,max_length=150); notes=serializers.CharField(required=False,allow_blank=True)
class InventorySerializer(serializers.ModelSerializer):
    initial_quantity=serializers.DecimalField(max_digits=14,decimal_places=2,min_value=0,write_only=True,required=False,default=0)
    class Meta: model=InventoryItem; fields=("public_id","item_type","name","quantity","initial_quantity","unit","low_stock_threshold","storage_location","storage_date","batch_reference","quality_status","quality_notes","created_at","updated_at"); read_only_fields=("public_id","quantity","created_at","updated_at")
    def validate_low_stock_threshold(self,value):
        if value is not None and value<0: raise serializers.ValidationError("Cannot be negative.")
        return value
    def create(self,data): return create_item(owner=self.context["request"].user,**data)
    def update(self,instance,data): return update_item(instance,**data)
