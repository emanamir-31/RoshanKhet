from django.db import transaction
from django.utils import timezone
from apps.market_prices.models import Commodity,MandiMarket,MarketPrice
from .normalizer import normalize,NormalizationError
from django.conf import settings
from django.db import models
from decimal import Decimal
from apps.notifications.services import NotificationService
import logging
import re

logger=logging.getLogger(__name__)

def normalize_market_name(value): return re.sub(r"\s+"," ",value).strip().casefold()


def _notify_watches(commodity, market, previous_price, current_price, price_date):
    if previous_price is None or current_price is None or previous_price == 0 or previous_price == current_price: return 0
    change=((current_price-previous_price).copy_abs()/previous_price)*Decimal("100")
    watches=commodity.watches.filter(enabled=True).select_related("user")
    watches=watches.filter(models.Q(city="")|models.Q(city__iexact=market.city),models.Q(district="")|models.Q(district__iexact=market.district))
    sent=0
    for watch in watches:
        threshold=watch.percentage_threshold if watch.percentage_threshold is not None else Decimal(str(settings.PRICE_ALERT_DEFAULT_PERCENT_THRESHOLD))
        if change>=threshold:
            NotificationService().create_price_notification(watch.user,f"{commodity.name} price changed",f"{commodity.name} changed by {change:.2f}% in {market.city}.",{"commodity":str(commodity.public_id),"market":str(market.public_id),"price_date":str(price_date),"previous_price":str(previous_price),"current_price":str(current_price),"change_percent":str(change.quantize(Decimal('0.01')))})
            sent+=1
    return sent

def ingest(provider):
    summary={"fetched":0,"created":0,"updated":0,"skipped":0,"failed":0}
    try: records=provider.fetch_prices()
    except Exception:
        logger.exception("Mandi price provider failed")
        summary["failed"]=1; summary["provider_error"]=True; return summary
    summary["fetched"]=len(records)
    for raw in records:
        try:
            data=normalize(raw)
            with transaction.atomic():
                commodity,_=Commodity.objects.update_or_create(slug=data["commodity_slug"],defaults={"name":data["commodity_name"],"category":data.get("category","") or "Crop","unit":data["unit"],"is_active":True})
                if data["source"]=="AMIS":
                    normalized=normalize_market_name(data["market_name"])
                    market,_=MandiMarket.objects.update_or_create(source="AMIS",normalized_name=normalized,defaults={"name":data["market_name"],"city":data["city"],"district":data["district"],"province":data["province"],"is_active":True})
                else:
                    market,_=MandiMarket.objects.update_or_create(external_id=data["market_external_id"],defaults={"name":data["market_name"],"city":data["city"],"district":data["district"],"province":data["province"],"is_active":True})
                existing=MarketPrice.objects.filter(commodity=commodity,market=market,price_date=data["price_date"],source=data["source"]).only("average_price").first(); previous=existing.average_price if existing else None
                defaults={"city":market.city,"district":market.district,"province":market.province,"market_name":market.name,"min_price":data["min_price"],"max_price":data["max_price"],"average_price":data["average_price"],"fqp":data.get("fqp"),"quantity":data.get("quantity"),"price_type":data.get("price_type","") or "","unit":data["unit"],"source_reference":data.get("source_reference","") or "","fetched_at":timezone.now(),"is_active":True}
                _,created=MarketPrice.objects.update_or_create(commodity=commodity,market=market,price_date=data["price_date"],source=data["source"],defaults=defaults)
                summary["created" if created else "updated"]+=1
                notified=_notify_watches(commodity,market,previous,data["average_price"],data["price_date"])
                if notified: summary["notifications"]=summary.get("notifications",0)+notified
        except (NormalizationError,KeyError,TypeError,ValueError) as exc:
            logger.warning("Mandi price record skipped: %s",exc); summary["failed"]+=1
        except Exception:
            logger.exception("Mandi price record ingestion failed"); summary["failed"]+=1
    return summary
