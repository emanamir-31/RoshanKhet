import django_filters
from .models import Crop

class CropFilter(django_filters.FilterSet):
    farm=django_filters.UUIDFilter(field_name="farm__public_id")
    crop_type=django_filters.CharFilter(field_name="crop_type",lookup_expr="iexact")
    class Meta:
        model=Crop
        fields=("farm","crop_type","status")
