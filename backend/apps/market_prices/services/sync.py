import logging
from django.db import transaction

from apps.market_prices.models import MandiMarket
from .ingestion import ingest

logger = logging.getLogger(__name__)


def sync_markets(provider):
    market_summary = {"discovered": 0, "created": 0, "updated": 0}
    try:
        markets = provider.fetch_markets()
    except Exception:
        logger.exception("AMIS market discovery failed; existing markets retained")
        markets = []
        market_summary["provider_error"] = True

    market_summary["discovered"] = len(markets)
    if markets:
        # AMIS's numeric first column is a per-response row number and can move
        # between market names. Clear old values before assigning today's map.
        MandiMarket.objects.filter(source="AMIS").update(external_id=None)
    for raw in markets:
        with transaction.atomic():
            _, created = MandiMarket.objects.update_or_create(
                source="AMIS",
                normalized_name=raw["normalized_name"],
                defaults={
                    "external_id": f"AMIS:{raw['source_market_id']}",
                    "name": raw["name"],
                    "city": raw["name"],
                    "district": raw["name"],
                    "province": "Punjab",
                    "is_active": True,
                },
            )
            market_summary["created" if created else "updated"] += 1

    return market_summary


def sync_amis(provider):
    return {"markets": sync_markets(provider), "prices": ingest(provider)}
