import uuid
import django_filters
from .models import MarketPrice
class MarketPriceFilter(django_filters.FilterSet):
    commodity=django_filters.CharFilter(method="filter_commodity"); market=django_filters.UUIDFilter(field_name="market__public_id"); date_from=django_filters.DateFilter(field_name="price_date",lookup_expr="gte"); date_to=django_filters.DateFilter(field_name="price_date",lookup_expr="lte")
    def filter_commodity(self,qs,name,value):
        try: return qs.filter(commodity__public_id=uuid.UUID(value))
        except (ValueError,TypeError): return qs.filter(commodity__slug__iexact=value)
    class Meta: model=MarketPrice; fields=("commodity","market","city","district","province","date_from","date_to")
