from django.db import transaction
from django.utils import timezone
from apps.market_prices.models import Commodity,MandiMarket,MarketPrice
from .normalizer import normalize,NormalizationError

def ingest(provider):
    summary={"fetched":0,"created":0,"updated":0,"skipped":0,"failed":0}
    records=provider.fetch_prices(); summary["fetched"]=len(records)
    for raw in records:
        try:
            data=normalize(raw)
            with transaction.atomic():
                commodity,_=Commodity.objects.update_or_create(slug=data["commodity_slug"],defaults={"name":data["commodity_name"],"category":data.get("category","") or "Crop","unit":data["unit"],"is_active":True})
                market,_=MandiMarket.objects.update_or_create(external_id=data["market_external_id"],defaults={"name":data["market_name"],"city":data["city"],"district":data["district"],"province":data["province"],"is_active":True})
                defaults={"city":market.city,"district":market.district,"province":market.province,"market_name":market.name,"min_price":data["min_price"],"max_price":data["max_price"],"average_price":data["average_price"],"unit":data["unit"],"source_reference":data.get("source_reference","") or "","fetched_at":timezone.now()}
                _,created=MarketPrice.objects.update_or_create(commodity=commodity,market=market,price_date=data["price_date"],source=data["source"],defaults=defaults)
                summary["created" if created else "updated"]+=1
        except (NormalizationError,KeyError,TypeError,ValueError): summary["failed"]+=1
        except Exception: summary["failed"]+=1
    return summary
