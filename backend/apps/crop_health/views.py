from django.db.models import Count
from django.shortcuts import get_object_or_404
from rest_framework import response,views
from apps.crops.models import Crop
from .models import CropHealthReport
from .serializers import CropHealthReportSerializer
from .services import generate_report
from drf_spectacular.utils import extend_schema
from drf_spectacular.types import OpenApiTypes
class CropMixin:
    def crop(self,request,crop_public_id):
        qs=Crop.objects.select_related("farm"); qs=qs if request.user.role=="ADMIN" else qs.filter(farm__owner=request.user); return get_object_or_404(qs,public_id=crop_public_id)
class LatestReport(CropMixin,views.APIView):
    @extend_schema(request=None,responses=CropHealthReportSerializer)
    def get(self,request,crop_public_id):
        report=CropHealthReport.objects.filter(crop=self.crop(request,crop_public_id)).order_by("-generated_at").first()
        if not report: return response.Response({"detail":"No report has been generated."},status=404)
        return response.Response(CropHealthReportSerializer(report).data)
class GenerateReport(CropMixin,views.APIView):
    @extend_schema(request=None,responses=CropHealthReportSerializer)
    def post(self,request,crop_public_id): return response.Response(CropHealthReportSerializer(generate_report(self.crop(request,crop_public_id))).data,status=201)
class Heatmap(CropMixin,views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self,request,crop_public_id):
        crop=self.crop(request,crop_public_id); points=crop.disease_scans.filter(is_valid_image=True,latitude__isnull=False,longitude__isnull=False).values("latitude","longitude","severity","predicted_disease","confidence")
        return response.Response({"crop":str(crop.public_id),"points":[{"latitude":p["latitude"],"longitude":p["longitude"],"severity":p["severity"],"disease":p["predicted_disease"],"confidence":p["confidence"]} for p in points]})
class Statistics(CropMixin,views.APIView):
    @extend_schema(responses=OpenApiTypes.OBJECT)
    def get(self,request,crop_public_id):
        crop=self.crop(request,crop_public_id); qs=crop.disease_scans.filter(is_valid_image=True); return response.Response({"crop":str(crop.public_id),"total":qs.count(),"by_severity":list(qs.values("severity").annotate(count=Count("id"))),"by_disease":list(qs.values("predicted_disease").annotate(count=Count("id")))})
