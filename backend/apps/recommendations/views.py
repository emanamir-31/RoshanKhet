from rest_framework import generics
from .models import Disease
from .serializers import DiseaseSerializer
class DiseaseList(generics.ListAPIView): serializer_class=DiseaseSerializer; queryset=Disease.objects.filter(is_active=True).select_related("recommendation")
class DiseaseDetail(generics.RetrieveAPIView): serializer_class=DiseaseSerializer; queryset=Disease.objects.filter(is_active=True).select_related("recommendation"); lookup_field="slug"
