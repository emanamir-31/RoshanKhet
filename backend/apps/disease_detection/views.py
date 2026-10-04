import logging
import hashlib

from django.conf import settings
from django.core.exceptions import ImproperlyConfigured
from rest_framework import generics,response,status
from common.permissions import IsFarmer
from .models import DiseaseScan
from .serializers import DiseaseScanSerializer
from .services.analysis import analyze
from .filters import DiseaseScanFilter
from rest_framework.parsers import MultiPartParser,FormParser

logger = logging.getLogger(__name__)

class OwnedScanMixin:
    def get_queryset(self):
        qs=DiseaseScan.objects.select_related("farmer","crop","crop__farm","disease","disease__recommendation")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role=="ADMIN" else qs.filter(farmer=self.request.user)

class AnalyzeView(generics.CreateAPIView):
    throttle_scope="disease_analysis"
    serializer_class=DiseaseScanSerializer; permission_classes=[IsFarmer]; parser_classes=[MultiPartParser,FormParser]
    def _logged_response(self, payload, http_status):
        logger.info("disease_response status=%s payload=%s", http_status, payload)
        return response.Response(payload, status=http_status)

    def create(self,request,*args,**kwargs):
        serializer=self.get_serializer(data=request.data); serializer.is_valid(raise_exception=True)
        image=serializer.validated_data["image"]
        position=image.tell()
        image.seek(0); upload_hash=hashlib.sha256(image.read()).hexdigest(); image.seek(position)
        logger.info("disease_image_received filename=%s content_type=%s bytes=%s sha256=%s", image.name, getattr(image,"content_type",None), image.size, upload_hash)
        try:
            scan=analyze(farmer=request.user,**serializer.validated_data)
        except ImproperlyConfigured as exc:
            logger.exception("disease_detection_configuration_error: %s", exc)
            return self._logged_response(
                {"code":"disease_configuration_error","message":"We couldn't identify this result correctly. Please try again."},
                status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        data=self.get_serializer(scan).data
        if not scan.is_valid_image: return self._logged_response({"accepted":False,"status":"invalid_image","code":scan.rejection_code,"message":scan.rejection_reason,"scan":data},status.HTTP_422_UNPROCESSABLE_ENTITY)
        if scan.inference_status=="UNCERTAIN": return self._logged_response({"accepted":False,"status":"uncertain","code":scan.rejection_code,"message":"We couldn't reliably identify a wheat disease from this image. Please take a clear close-up photo of the affected wheat leaf.","top3":scan.alternatives,"scan":data},status.HTTP_200_OK)
        return self._logged_response({"accepted":True,"status":"accepted","scan":data},status.HTTP_201_CREATED)
class HistoryView(OwnedScanMixin,generics.ListAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); filterset_class=DiseaseScanFilter
class ScanDetailView(OwnedScanMixin,generics.RetrieveAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); lookup_field="public_id"
