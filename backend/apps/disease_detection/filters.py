import django_filters
from .models import DiseaseScan
class DiseaseScanFilter(django_filters.FilterSet):
    crop=django_filters.UUIDFilter(field_name="crop__public_id"); disease=django_filters.CharFilter(field_name="prediction_label",lookup_expr="iexact"); accepted=django_filters.BooleanFilter(field_name="is_valid_image"); date_from=django_filters.DateFilter(field_name="created_at__date",lookup_expr="gte"); date_to=django_filters.DateFilter(field_name="created_at__date",lookup_expr="lte")
    class Meta: model=DiseaseScan; fields=("crop","disease","accepted","date_from","date_to")
