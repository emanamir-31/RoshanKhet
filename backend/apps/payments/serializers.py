from rest_framework import serializers
from apps.orders.models import Order
from .models import PaymentTransaction
class InitiateSerializer(serializers.Serializer):
    order=serializers.SlugRelatedField(slug_field="public_id",queryset=Order.objects.all()); test_scenario=serializers.ChoiceField(choices=("SUCCESS","FAILED"),required=False)
    payment_method=serializers.ChoiceField(choices=("easypaisa","payfast"),required=False)
class CallbackSerializer(serializers.Serializer):
    reference=serializers.CharField(); test_scenario=serializers.ChoiceField(choices=("SUCCESS","FAILED"),required=False); success=serializers.BooleanField(required=False)
class PaymentSerializer(serializers.ModelSerializer):
    order=serializers.UUIDField(source="order.public_id",read_only=True); payer=serializers.UUIDField(source="payer.public_id",read_only=True)
    class Meta: model=PaymentTransaction; fields=("public_id","order","payer","amount","currency","provider","provider_reference","status","failure_reason","provider_metadata","created_at","updated_at","completed_at"); read_only_fields=fields
class ReceiptSerializer(serializers.ModelSerializer):
    order=serializers.UUIDField(source="order.public_id",read_only=True)
    class Meta: model=PaymentTransaction; fields=("public_id","order","amount","currency","provider","provider_reference","status","completed_at"); read_only_fields=fields
