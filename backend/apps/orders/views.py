from django.db.models import Q
from rest_framework import decorators,response,viewsets
from common.permissions import IsBuyer,IsMarketplaceParticipant
from .models import Order
from .serializers import OrderSerializer
from .services import transition
class OrderViewSet(viewsets.ModelViewSet):
    serializer_class=OrderSerializer; queryset=Order.objects.none(); lookup_field="public_id"; http_method_names=("get","post","head","options")
    def get_queryset(self):
        qs=Order.objects.select_related("buyer","seller","listing")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role in ("ADMIN","SUPER_ADMIN") or self.request.user.is_staff else qs.filter(Q(buyer=self.request.user)|Q(seller=self.request.user))
    def get_permissions(self): return [IsBuyer()] if self.action=="create" else [IsMarketplaceParticipant()]
    @decorators.action(detail=True,methods=["post"])
    def confirm(self,r,public_id=None): return response.Response(self.get_serializer(transition(self.get_object(),r.user,"confirm")).data)
    @decorators.action(detail=True,methods=["post"],url_path="dispatch",url_name="dispatch")
    def dispatch_order(self,r,public_id=None): return response.Response(self.get_serializer(transition(self.get_object(),r.user,"dispatch")).data)
    @decorators.action(detail=True,methods=["post"])
    def deliver(self,r,public_id=None): return response.Response(self.get_serializer(transition(self.get_object(),r.user,"deliver")).data)
    @decorators.action(detail=True,methods=["post"])
    def cancel(self,r,public_id=None): return response.Response(self.get_serializer(transition(self.get_object(),r.user,"cancel")).data)
