from decimal import Decimal
from rest_framework import serializers
from django.utils import timezone
from .models import Commodity,MarketPrice,MandiMarket,PriceWatch
class CommoditySerializer(serializers.ModelSerializer):
    class Meta: model=Commodity; fields=("public_id","slug","name","category","unit","updated_at")
class MarketPriceSerializer(serializers.ModelSerializer):
    commodity=CommoditySerializer(read_only=True)
    market=serializers.SlugRelatedField(slug_field="public_id",read_only=True)
    market_id=serializers.SerializerMethodField()
    latest_price=serializers.DecimalField(source="average_price",max_digits=12,decimal_places=2,read_only=True)
    days_old=serializers.SerializerMethodField()
    is_today=serializers.SerializerMethodField()
    def get_days_old(self,obj): return max((timezone.localdate()-obj.price_date).days,0)
    def get_is_today(self,obj): return obj.price_date==timezone.localdate()
    def get_market_id(self,obj):
        value=obj.market.external_id if obj.market else None
        return int(value.split(":",1)[1]) if value and value.startswith("AMIS:") else value
    class Meta: model=MarketPrice; fields=("public_id","commodity","market","market_id","city","province","district","market_name","min_price","max_price","fqp","quantity","average_price","latest_price","price_type","unit","price_date","days_old","is_today","source","source_reference","fetched_at","updated_at")
class MarketLatestPriceSerializer(serializers.ModelSerializer):
    market_id=serializers.SerializerMethodField(); market=serializers.CharField(source="name",read_only=True); market_name=serializers.CharField(source="name",read_only=True)
    commodity=serializers.SerializerMethodField(); has_price=serializers.SerializerMethodField()
    latest_price=serializers.DecimalField(source="_latest_price",max_digits=12,decimal_places=2,allow_null=True,read_only=True)
    average_price=serializers.DecimalField(source="_latest_price",max_digits=12,decimal_places=2,allow_null=True,read_only=True)
    min_price=serializers.DecimalField(source="_min_price",max_digits=12,decimal_places=2,allow_null=True,read_only=True)
    max_price=serializers.DecimalField(source="_max_price",max_digits=12,decimal_places=2,allow_null=True,read_only=True)
    fqp=serializers.DecimalField(source="_fqp",max_digits=12,decimal_places=2,allow_null=True,read_only=True)
    quantity=serializers.DecimalField(source="_quantity",max_digits=14,decimal_places=2,allow_null=True,read_only=True)
    price_type=serializers.CharField(source="_price_type",allow_null=True,read_only=True); price_date=serializers.DateField(source="_price_date",allow_null=True,read_only=True)
    unit=serializers.CharField(source="_unit",allow_null=True,read_only=True); days_old=serializers.SerializerMethodField(); is_today=serializers.SerializerMethodField(); source=serializers.SerializerMethodField()
    def get_market_id(self,obj):
        value=obj.external_id
        return int(value.split(":",1)[1]) if value and value.startswith("AMIS:") else value
    def get_commodity(self,obj): return {"slug":"wheat","name":"Wheat"}
    def get_has_price(self,obj): return obj._price_date is not None
    def get_days_old(self,obj): return (timezone.localdate()-obj._price_date).days if obj._price_date else None
    def get_is_today(self,obj): return obj._price_date==timezone.localdate() if obj._price_date else False
    def get_source(self,obj): return "AMIS"
    class Meta: model=MandiMarket; fields=("public_id","market_id","market","market_name","city","district","province","commodity","has_price","latest_price","average_price","min_price","max_price","fqp","quantity","price_type","unit","price_date","days_old","is_today","source")
class MarketSerializer(serializers.ModelSerializer):
    class Meta: model=MandiMarket; fields=("public_id","name","city","district","province","updated_at")
class PriceWatchSerializer(serializers.ModelSerializer):
    commodity=serializers.SlugRelatedField(slug_field="public_id",queryset=Commodity.objects.filter(is_active=True))
    percentage_threshold=serializers.DecimalField(max_digits=5,decimal_places=2,min_value=Decimal("0.01"),max_value=Decimal("100"),required=False,allow_null=True)
    class Meta: model=PriceWatch; fields=("id","commodity","city","district","percentage_threshold","enabled","created_at"); read_only_fields=("id","created_at")
