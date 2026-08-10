from rest_framework import serializers
from .models import Commodity,MarketPrice,MandiMarket,PriceWatch
class CommoditySerializer(serializers.ModelSerializer):
    class Meta: model=Commodity; fields=("public_id","slug","name","category","unit","updated_at")
class MarketPriceSerializer(serializers.ModelSerializer):
    commodity=CommoditySerializer(read_only=True)
    market=serializers.SlugRelatedField(slug_field="public_id",read_only=True)
    class Meta: model=MarketPrice; fields=("public_id","commodity","market","city","province","district","market_name","min_price","max_price","average_price","unit","price_date","source","source_reference","fetched_at","updated_at")
class MarketSerializer(serializers.ModelSerializer):
    class Meta: model=MandiMarket; fields=("public_id","name","city","district","province","updated_at")
class PriceWatchSerializer(serializers.ModelSerializer):
    commodity=serializers.SlugRelatedField(slug_field="public_id",queryset=Commodity.objects.filter(is_active=True))
    class Meta: model=PriceWatch; fields=("id","commodity","city","district","percentage_threshold","enabled","created_at"); read_only_fields=("id","created_at")
