from rest_framework import viewsets
from .models import Crop
from .serializers import CropSerializer
from common.permissions import IsFarmer,IsFarmerOrAdmin
from .filters import CropFilter
class CropViewSet(viewsets.ModelViewSet):
    serializer_class=CropSerializer; lookup_field="public_id"; queryset=Crop.objects.none(); permission_classes=[IsFarmerOrAdmin]; filterset_class=CropFilter
    def get_permissions(self): return [IsFarmer()] if self.action=="create" else [IsFarmerOrAdmin()]
    def get_queryset(self):
        qs=Crop.objects.select_related("farm","farm__owner")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role in ("ADMIN", "SUPER_ADMIN") else qs.filter(farm__owner=self.request.user)
