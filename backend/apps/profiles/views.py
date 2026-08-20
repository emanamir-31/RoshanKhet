from rest_framework import generics,response,views
from .serializers import ProfileSerializer
from drf_spectacular.utils import extend_schema
from rest_framework import serializers
from apps.crops.models import Crop
from apps.disease_detection.models import DiseaseScan
from apps.marketplace.models import Listing
from apps.orders.models import Order
class ActivitySerializer(serializers.Serializer):
    diagnoses=serializers.ListField(read_only=True); listings=serializers.ListField(read_only=True); orders=serializers.ListField(read_only=True); harvests=serializers.ListField(read_only=True)
class MyProfile(generics.RetrieveUpdateAPIView):
    serializer_class=ProfileSerializer
    def get_object(self): return self.request.user
class Activity(views.APIView):
    @extend_schema(responses=ActivitySerializer)
    def get(self,request):
        diagnoses=list(DiseaseScan.objects.filter(farmer=request.user).values("public_id","prediction_label","confidence","created_at")[:20])
        listings=list(Listing.objects.filter(seller=request.user).values("public_id","title","status","quantity","quantity_unit","created_at")[:20])
        orders=list(Order.objects.filter(buyer=request.user).select_related("listing").values("public_id","listing__title","status","total_amount","placed_at")[:20])
        harvests=list(Crop.objects.filter(farm__owner=request.user,status=Crop.Status.HARVESTED).select_related("farm").values("public_id","farm__public_id","crop_type","variety","actual_harvest_date")[:20])
        return response.Response({"diagnoses":diagnoses,"listings":listings,"orders":orders,"harvests":harvests})
