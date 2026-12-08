import logging
import hashlib

from rest_framework import generics,response,status
from common.permissions import IsFarmer
from .models import DiseaseScan
from .serializers import DiseaseScanSerializer
from .services.analysis import analyze, SavedScanAnalysisError
from .filters import DiseaseScanFilter
from rest_framework.parsers import MultiPartParser,FormParser

logger = logging.getLogger(__name__)

class OwnedScanMixin:
    def get_queryset(self):
        qs=DiseaseScan.objects.select_related("farmer","crop","crop__farm","disease","disease__recommendation")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role in ("ADMIN", "SUPER_ADMIN") else qs.filter(farmer=self.request.user)

class AnalyzeView(generics.CreateAPIView):
    throttle_scope="disease_analysis"
    serializer_class=DiseaseScanSerializer; permission_classes=[IsFarmer]; parser_classes=[MultiPartParser,FormParser]
    def _logged_response(self, payload, http_status):
        scan = payload.get('scan') or {}
        logger.info("disease_response status=%s scan=%s source=%s code=%s accepted=%s", http_status, scan.get('public_id'), scan.get('capture_source'), payload.get('code'), payload.get('accepted'))
        return response.Response(payload, status=http_status)

    def create(self,request,*args,**kwargs):
        serializer=self.get_serializer(data=request.data); serializer.is_valid(raise_exception=True)
        image=serializer.validated_data["image"]
        image.seek(0)
        upload_sha256=hashlib.sha256(image.read()).hexdigest()
        image.seek(0)
        logger.info("disease_image_received source=%s content_type=%s bytes=%s sha256=%s", serializer.validated_data["capture_source"], getattr(image,"content_type",None), image.size, upload_sha256)
        try:
            scan=analyze(farmer=request.user,**serializer.validated_data)
        except SavedScanAnalysisError as exc:
            logger.exception("disease_analysis_failed saved_scan=%s", exc.scan.public_id)
            return self._logged_response(
                {"accepted":False,"status":"ERROR","diagnosis":None,"confidence":None,
                 "code":"disease_configuration_error" if exc.configuration_error else "disease_processing_error",
                 "message":exc.scan.rejection_reason,"scan":self.get_serializer(exc.scan).data,"upload_sha256":upload_sha256},
                status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        data=self.get_serializer(scan).data
        debug_predictions=scan.alternatives
        if not scan.is_valid_image:
            return self._logged_response({
                "accepted":False,"status":"invalid_image","diagnosis":None,"confidence":None,
                "code":scan.rejection_code,"message":scan.rejection_reason,
                "debug_predictions":debug_predictions,"scan":data,"upload_sha256":upload_sha256,
            },status.HTTP_422_UNPROCESSABLE_ENTITY)
        if scan.inference_status=="UNCLASSIFIED":
            return self._logged_response({
                "accepted":False,"status":"uncertain","diagnosis":None,"confidence":None,
                "code":scan.rejection_code,"message":scan.rejection_reason or "We couldn't confidently identify the wheat condition. Please take another clear close-up photo of the affected area.",
                "debug_predictions":debug_predictions,"scan":data,"upload_sha256":upload_sha256,
            },status.HTTP_200_OK)
        diagnosis={
            "class":scan.predicted_disease,
            "code":scan.prediction_label,
            "confidence":float(scan.confidence) if scan.confidence is not None else None,
        }
        return self._logged_response({
            "accepted":True,"status":"diagnosed","diagnosis":diagnosis,
            "confidence":diagnosis["confidence"],"scan":data,"upload_sha256":upload_sha256,
        },status.HTTP_201_CREATED)
class HistoryView(OwnedScanMixin,generics.ListAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); filterset_class=DiseaseScanFilter
class ScanDetailView(OwnedScanMixin,generics.RetrieveAPIView): serializer_class=DiseaseScanSerializer; queryset=DiseaseScan.objects.none(); lookup_field="public_id"
