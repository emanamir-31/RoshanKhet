from django.core.exceptions import ImproperlyConfigured
from rest_framework import generics,response,status
from common.permissions import IsFarmer
from .models import DiseaseScan
from .serializers import DiseaseScanSerializer
from .services.analysis import analyze
from .filters import DiseaseScanFilter
from rest_framework.parsers import MultiPartParser,FormParser

class OwnedScanMixin:
    def get_queryset(self):
        qs=DiseaseScan.objects.select_related("farmer","crop","crop__farm","disease","disease__recommendation")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role=="ADMIN" else qs.filter(farmer=self.request.user)

class AnalyzeView(generics.CreateAPIView):
    throttle_scope="disease_analysis"
    serializer_class=DiseaseScanSerializer; permission_classes=[IsFarmer]; parser_classes=[MultiPartParser,FormParser]
    def create(self,request,*args,**kwargs):
        serializer=self.get_serializer(data=request.data); serializer.is_valid(raise_exception=True)
        try:
            scan=analyze(farmer=request.user,**serializer.validated_data)
        except ImproperlyConfigured as exc:
            return response.Response({"detail":str(exc),"code":"disease_model_unavailable"},status=status.HTTP_503_SERVICE_UNAVAILABLE)
        data=self.get_serializer(scan).data
        if not scan.is_valid_image: return response.Response({"accepted":False,"code":scan.rejection_code,"message":scan.rejection_reason,"scan":data},status=status.HTTP_422_UNPROCESSABLE_ENTITY)
        if scan.inference_status=="UNCERTAIN": return response.Response({"accepted":False,"status":"uncertain","code":scan.rejection_code,"message":scan.rejection_reason,"top3":scan.alternatives,"scan":data},status=status.HTTP_200_OK)
        return response.Response({"accepted":True,"status":"accepted","scan":data},status=status.HTTP_201_CREATED)
class HistoryView(OwnedScanMixin,generics.ListAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); filterset_class=DiseaseScanFilter
class ScanDetailView(OwnedScanMixin,generics.RetrieveAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); lookup_field="public_id"
