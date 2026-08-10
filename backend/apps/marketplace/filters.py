import django_filters
from django.db.models import Q
from .models import Listing
class ListingFilter(django_filters.FilterSet):
    min_price=django_filters.NumberFilter(field_name="price",lookup_expr="gte"); max_price=django_filters.NumberFilter(field_name="price",lookup_expr="lte"); search=django_filters.CharFilter(method="filter_search")
    def filter_search(self,qs,name,value): return qs.filter(Q(title__icontains=value)|Q(description__icontains=value))
    class Meta: model=Listing; fields=("category","crop_type","city","district","province","min_price","max_price")
