from django.db.models import F,Window,OuterRef,Subquery
from django.db.models.functions import RowNumber
from django.utils import timezone
from django.shortcuts import get_object_or_404
from datetime import date
from rest_framework import generics,response,serializers,views,viewsets,filters
from drf_spectacular.utils import extend_schema,OpenApiParameter
from .models import Commodity,MarketPrice,MandiMarket,PriceWatch
from .serializers import CommoditySerializer,MarketPriceSerializer,MarketLatestPriceSerializer,MarketSerializer,PriceWatchSerializer
from .filters import MarketPriceFilter

BASE=MarketPrice.objects.select_related("commodity","market").filter(is_active=True).exclude(source__iexact="mock-development")

def latest_market_queryset(params):
    latest=MarketPrice.objects.filter(market=OuterRef("pk"),commodity__slug="wheat",source="AMIS",is_active=True)
    as_of=(params.get("date") or params.get("as_of") or "").strip()
    if as_of:
        try: latest=latest.filter(price_date__lte=date.fromisoformat(as_of))
        except ValueError: raise serializers.ValidationError({"date":"Use YYYY-MM-DD."})
    latest=latest.order_by("-price_date","-updated_at")
    fields={"_latest_price":"average_price","_min_price":"min_price","_max_price":"max_price","_fqp":"fqp","_quantity":"quantity","_price_type":"price_type","_price_date":"price_date","_unit":"unit"}
    annotations={}
    for name,field in fields.items():
        field_qs=latest
        if field not in ("price_date","unit","price_type"):
            field_qs=field_qs.filter(**{f"{field}__isnull":False})
        annotations[name]=Subquery(field_qs.values(field)[:1])
    qs=MandiMarket.objects.filter(source="AMIS",is_active=True).annotate(**annotations)
    search=(params.get("search") or "").strip()
    if search: qs=qs.filter(name__icontains=search)
    city=(params.get("city") or "").strip()
    if city: qs=qs.filter(city__iexact=city)
    commodity=(params.get("commodity") or "wheat").strip().lower()
    if commodity not in ("wheat",): qs=qs.none()
    freshness=params.get("freshness","all")
    today=timezone.localdate()
    if freshness=="today": qs=qs.filter(_price_date=today)
    elif freshness=="recent": qs=qs.filter(_price_date__isnull=False).exclude(_price_date=today)
    elif freshness=="no_data": qs=qs.filter(_price_date__isnull=True)
    else: qs=qs.filter(_price_date__isnull=False)
    sort=params.get("sort","market_az")
    order={"market_az":("normalized_name",),"market_za":("-normalized_name",),"price_low":(F("_latest_price").asc(nulls_last=True),),"price_high":(F("_latest_price").desc(nulls_last=True),),"newest":(F("_price_date").desc(nulls_last=True),"normalized_name")}.get(sort,("normalized_name",))
    return qs.order_by(*order)

class PriceList(generics.ListAPIView):
    serializer_class=MarketLatestPriceSerializer
    def get_queryset(self): return latest_market_queryset(self.request.query_params)

class CurrentPrices(PriceList):
    pass

class LegacyCurrentPrices(PriceList):
    def get_queryset(self):
        filtered=MarketPriceFilter(self.request.query_params,queryset=BASE).qs
        return filtered.annotate(_rank=Window(expression=RowNumber(),partition_by=(F("commodity_id"),F("market_id")),order_by=(F("price_date").desc(),F("updated_at").desc()))).filter(_rank=1).order_by("commodity__name","market__city")
    filterset_class=None
class History(PriceList):
    serializer_class=MarketPriceSerializer; filterset_class=MarketPriceFilter
    def get_queryset(self): return BASE.order_by("price_date","market__city")
class MarketHistory(views.APIView):
    def get(self,request):
        market_value=request.query_params.get("market_id")
        if not market_value: raise serializers.ValidationError({"market_id":"This query parameter is required."})
        market=get_object_or_404(MandiMarket,public_id=market_value,source="AMIS",is_active=True)
        qs=MarketPrice.objects.filter(market=market,commodity__slug="wheat",source="AMIS",is_active=True).order_by("price_date")
        date_from=request.query_params.get("from") or request.query_params.get("date_from")
        date_to=request.query_params.get("to") or request.query_params.get("date_to")
        try:
            if date_from: qs=qs.filter(price_date__gte=date.fromisoformat(date_from))
            if date_to: qs=qs.filter(price_date__lte=date.fromisoformat(date_to))
        except ValueError: raise serializers.ValidationError({"date":"Use YYYY-MM-DD."})
        history=[{"price_date":row.price_date.isoformat(),"latest_price":row.average_price,"min_price":row.min_price,"max_price":row.max_price,"fqp":row.fqp,"quantity":row.quantity,"price_type":row.price_type,"unit":row.unit} for row in qs]
        return response.Response({"market_id":market.public_id,"market":market.name,"commodity":"Wheat","source":"AMIS","history":history})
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
