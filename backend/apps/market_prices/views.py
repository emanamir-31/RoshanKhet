from django.db.models import F,Window
from django.db.models.functions import RowNumber
from rest_framework import generics,response,serializers,views,viewsets
from drf_spectacular.utils import extend_schema,OpenApiParameter
from .models import Commodity,MarketPrice,MandiMarket,PriceWatch
from .serializers import CommoditySerializer,MarketPriceSerializer,MarketSerializer,PriceWatchSerializer
from .filters import MarketPriceFilter

BASE=MarketPrice.objects.select_related("commodity","market")
class PriceList(generics.ListAPIView): serializer_class=MarketPriceSerializer; queryset=BASE; filterset_class=MarketPriceFilter
class CurrentPrices(PriceList):
    def get_queryset(self):
        filtered=MarketPriceFilter(self.request.query_params,queryset=BASE).qs
        return filtered.annotate(_rank=Window(expression=RowNumber(),partition_by=(F("commodity_id"),F("market_id")),order_by=(F("price_date").desc(),F("updated_at").desc()))).filter(_rank=1).order_by("commodity__name","market__city")
    filterset_class=None
class History(PriceList):
    def get_queryset(self): return BASE.order_by("price_date","market__city")
class Commodities(generics.ListAPIView): serializer_class=CommoditySerializer; queryset=Commodity.objects.filter(is_active=True).order_by("name")
class Markets(generics.ListAPIView): serializer_class=MarketSerializer; queryset=MandiMarket.objects.filter(is_active=True).order_by("city","name"); filterset_fields=("city","district","province")
class Compare(views.APIView):
    @extend_schema(parameters=[OpenApiParameter("commodity",str,required=True)],responses=dict)
    def get(self,request):
        value=request.query_params.get("commodity")
        if not value: raise serializers.ValidationError({"commodity":"This query parameter is required."})
        filtered=MarketPriceFilter({"commodity":value},queryset=BASE).qs
        commodity=filtered.first().commodity if filtered.exists() else None
        if not commodity: return response.Response({"detail":"Commodity prices not found."},status=404)
        latest=filtered.annotate(_rank=Window(expression=RowNumber(),partition_by=(F("market_id"),),order_by=(F("price_date").desc(),F("updated_at").desc()))).filter(_rank=1).order_by("market__city","market__name")
        return response.Response({"commodity":CommoditySerializer(commodity).data,"prices":MarketPriceSerializer(latest,many=True,context={"request":request}).data})
class PriceWatchViewSet(viewsets.ModelViewSet):
    serializer_class=PriceWatchSerializer; queryset=PriceWatch.objects.none(); http_method_names=("get","post","patch","delete","head","options")
    def get_queryset(self): return PriceWatch.objects.none() if getattr(self,"swagger_fake_view",False) else PriceWatch.objects.filter(user=self.request.user).select_related("commodity")
    def perform_create(self,s): s.save(user=self.request.user)
