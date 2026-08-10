from rest_framework import generics,response,views
from .serializers import ProfileSerializer
from drf_spectacular.utils import extend_schema
from rest_framework import serializers
class ActivitySerializer(serializers.Serializer):
    diagnoses=serializers.ListField(read_only=True); listings=serializers.ListField(read_only=True); orders=serializers.ListField(read_only=True); harvests=serializers.ListField(read_only=True)
class MyProfile(generics.RetrieveUpdateAPIView):
    serializer_class=ProfileSerializer
    def get_object(self): return self.request.user
class Activity(views.APIView):
    @extend_schema(responses=ActivitySerializer)
    def get(self,request):
        # P0 contract only. Later phases can populate these collections without changing the shape.
        return response.Response({"diagnoses":[],"listings":[],"orders":[],"harvests":[]})
