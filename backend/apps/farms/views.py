from rest_framework import viewsets
from .models import Farm
from .serializers import FarmSerializer
from common.permissions import IsFarmer,IsFarmerOrAdmin
class FarmViewSet(viewsets.ModelViewSet):
    serializer_class=FarmSerializer; lookup_field="public_id"; queryset=Farm.objects.none(); permission_classes=[IsFarmerOrAdmin]
    def get_permissions(self): return [IsFarmer()] if self.action=="create" else [IsFarmerOrAdmin()]
    def get_queryset(self):
        qs=Farm.objects.select_related("owner")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role in ("ADMIN", "SUPER_ADMIN") else qs.filter(owner=self.request.user)
    def perform_create(self,s): s.save(owner=self.request.user)
