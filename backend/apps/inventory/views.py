from django.db.models import Sum,Count,F
from rest_framework import decorators,response,viewsets
from common.permissions import IsFarmer,IsFarmerOrAdmin
from .models import InventoryItem,InventoryTransaction
from .serializers import InventorySerializer,TransactionSerializer,StockActionSerializer
from .services import mutate
class InventoryViewSet(viewsets.ModelViewSet):
    serializer_class=InventorySerializer; queryset=InventoryItem.objects.none(); lookup_field="public_id"; http_method_names=("get","post","patch","head","options")
    def get_permissions(self): return [IsFarmer()] if self.action in ("create","update","partial_update","stock_in","stock_out","adjust") else [IsFarmerOrAdmin()]
    def get_queryset(self):
        qs=InventoryItem.objects.select_related("owner")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role=="ADMIN" else qs.filter(owner=self.request.user)
    def _mutation(self,request,kind):
        serializer=StockActionSerializer(data=request.data); serializer.is_valid(raise_exception=True); data=serializer.validated_data; requested=data.pop("transaction_type",None)
        if kind=="ADJUSTMENT" and requested: kind=requested  # Compatibility with the earlier generic adjustment endpoint.
        entry=mutate(self.get_object(),kind,**data); return response.Response(TransactionSerializer(entry).data,status=201)
    @decorators.action(detail=True,methods=["post"],url_path="stock-in")
    def stock_in(self,r,public_id=None): return self._mutation(r,"STOCK_IN")
    @decorators.action(detail=True,methods=["post"],url_path="stock-out")
    def stock_out(self,r,public_id=None): return self._mutation(r,"STOCK_OUT")
    @decorators.action(detail=True,methods=["post"])
    def adjust(self,r,public_id=None): return self._mutation(r,"ADJUSTMENT")
    @decorators.action(detail=True,methods=["get"])
    def transactions(self,r,public_id=None): return response.Response(TransactionSerializer(self.get_object().transactions.all(),many=True).data)
    @decorators.action(detail=False,methods=["get"])
    def reports(self,r):
        qs=self.get_queryset(); totals=list(qs.values("item_type").annotate(total_quantity=Sum("quantity"),item_count=Count("id"))); totals_by_unit=list(qs.values("item_type","unit").annotate(total_quantity=Sum("quantity"),item_count=Count("id")))
        transactions=InventoryTransaction.objects.filter(inventory_item__in=qs); recent=transactions.select_related("inventory_item")[:10]
        low=qs.filter(low_stock_threshold__isnull=False,quantity__lte=F("low_stock_threshold"))
        flows=list(transactions.values("transaction_type").annotate(total_quantity=Sum("quantity"),transaction_count=Count("id")))
        return response.Response({"total_inventory_items":qs.count(),"by_type":totals,"by_type_and_unit":totals_by_unit,"transaction_totals":flows,"low_stock_items":InventorySerializer(low,many=True).data,"recent_transactions":TransactionSerializer(recent,many=True).data})
