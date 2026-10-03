import logging
import time
from datetime import timedelta

from django.db.models import Max
from django.utils import timezone

from apps.market_prices.models import MandiSyncState, MarketPrice
from .ingestion import ingest

logger = logging.getLogger(__name__)

AMIS_RETENTION_DAYS = 60


def retention_cutoff(today=None):
    """Return the first date in the rolling 60-day AMIS history window."""
    today = today or timezone.localdate()
    return today - timedelta(days=AMIS_RETENTION_DAYS - 1)


def prune_expired_prices(today=None):
    """Keep 60 days plus one last-known row for markets with no recent rate."""
    cutoff = retention_cutoff(today)
    amis = MarketPrice.objects.filter(source="AMIS", is_active=True)
    recent_market_ids = amis.filter(price_date__gte=cutoff).values("market_id")
    fallback_markets = (
        amis.filter(price_date__lt=cutoff)
        .exclude(market_id__in=recent_market_ids)
        .values("market_id")
        .annotate(last_date=Max("price_date"))
    )
    keep_ids = []
    for item in fallback_markets:
        row_id = (
            amis.filter(market_id=item["market_id"], price_date=item["last_date"])
            .order_by("-updated_at")
            .values_list("id", flat=True)
            .first()
        )
        if row_id: keep_ids.append(row_id)
    deleted, _ = amis.filter(price_date__lt=cutoff).exclude(id__in=keep_ids).delete()
    return deleted


class RecordsProvider:
    def __init__(self, records): self.records = records
    def fetch_prices(self): return self.records


def sync_date(provider, day):
    records = provider.fetch_ingestion_prices_for_date(day)
    summary = ingest(RecordsProvider(records))
    return summary


def get_sync_state():
    state, _ = MandiSyncState.objects.get_or_create(provider="AMIS", commodity="Wheat")
    return state


def backfill(provider, start_date, end_date=None, max_days=30, stdout=None):
    state = get_sync_state(); end_date = end_date or timezone.localdate()
    start_date = max(start_date, retention_cutoff(end_date))
    current = max(start_date, state.last_backfilled_date + timedelta(days=1)) if state.last_backfilled_date else start_date
    totals = {"dates_processed": 0, "dates_with_data": 0, "dates_without_data": 0, "created": 0, "updated": 0, "failed": 0}
    while current <= end_date and (max_days is None or totals["dates_processed"] < max_days):
        try:
            summary = sync_date(provider, current)
            count = summary["fetched"]
            totals["dates_with_data" if count else "dates_without_data"] += 1
            for key in ("created", "updated", "failed"): totals[key] += summary[key]
            state.last_backfilled_date = current
            state.last_successful_sync = timezone.now()
            state.last_error = ""
            state.save(update_fields=("last_backfilled_date", "last_successful_sync", "last_error", "updated_at"))
            if stdout: stdout.write(f"[AMIS] {current}: {count} records")
        except Exception as exc:
            state.last_error = f"{current}: {exc}"
            state.save(update_fields=("last_error", "updated_at"))
            totals["failed"] += 1
            logger.exception("AMIS historical sync failed for %s", current)
            if stdout: stdout.write(f"[AMIS] {current}: failed ({exc})")
            break
        totals["dates_processed"] += 1
        current += timedelta(days=1)
        if provider.request_delay: time.sleep(provider.request_delay)
    totals["next_date"] = current if current <= end_date else None
    totals["deleted_expired"] = prune_expired_prices(end_date)
    return totals


def sync_recent(provider, days=AMIS_RETENTION_DAYS, stdout=None):
    days = max(1, min(days, AMIS_RETENTION_DAYS))
    latest = MarketPrice.objects.filter(source="AMIS").aggregate(day=Max("price_date"))["day"]
    today = timezone.localdate()
    start = min(latest + timedelta(days=1), today - timedelta(days=days - 1)) if latest else today - timedelta(days=days - 1)
    totals = {"dates_processed": 0, "created": 0, "updated": 0, "failed": 0}
    current = start
    while current <= today:
        try:
            summary = sync_date(provider, current)
            for key in ("created", "updated", "failed"): totals[key] += summary[key]
            if stdout: stdout.write(f"[AMIS] {current}: {summary['fetched']} records")
        except Exception as exc:
            logger.exception("AMIS daily sync failed for %s", current); totals["failed"] += 1
        totals["dates_processed"] += 1; current += timedelta(days=1)
        if provider.request_delay and current <= today: time.sleep(provider.request_delay)
    totals["deleted_expired"] = prune_expired_prices(today)
    state=get_sync_state(); state.oldest_source_date=retention_cutoff(today); state.last_successful_sync=timezone.now(); state.last_error="" if not totals["failed"] else f"{totals['failed']} date(s) failed"; state.save(update_fields=("oldest_source_date","last_successful_sync","last_error","updated_at"))
    return totals


def sync_missing_last_known(provider, lookback_days=730, stdout=None):
    """Scrape backward for one genuine AMIS fallback for each unpriced market."""
    from .ingestion import normalize_market_name
    from apps.market_prices.models import MandiMarket

    today = timezone.localdate()
    cutoff = retention_cutoff(today)
    priced_market_ids = MarketPrice.objects.filter(
        source="AMIS", is_active=True, price_date__gte=cutoff
    ).values("market_id")
    missing = {
        market.normalized_name: market.name
        for market in MandiMarket.objects.filter(source="AMIS", is_active=True)
        .exclude(id__in=priced_market_ids)
    }
    totals = {
        "markets_missing": len(missing), "markets_found": 0,
        "dates_checked": 0, "created": 0, "updated": 0, "failed": 0,
    }
    day = cutoff - timedelta(days=1)
    for _ in range(max(0, lookback_days)):
        if not missing: break
        try:
            records = provider.fetch_ingestion_prices_for_date(day)
            matches = [
                row for row in records
                if normalize_market_name(row["market_name"]) in missing
            ]
            if matches:
                summary = ingest(RecordsProvider(matches))
                for key in ("created", "updated", "failed"):
                    totals[key] += summary[key]
                for row in matches:
                    normalized = normalize_market_name(row["market_name"])
                    if normalized in missing:
                        if stdout: stdout.write(f"[AMIS fallback] {missing[normalized]}: {day}")
                        missing.pop(normalized)
                        totals["markets_found"] += 1
        except Exception as exc:
            totals["failed"] += 1
            logger.warning("AMIS fallback scan failed for %s: %s", day, exc)
        totals["dates_checked"] += 1
        day -= timedelta(days=1)
        if provider.request_delay: time.sleep(provider.request_delay)
    totals["markets_unresolved"] = sorted(missing.values())
    totals["deleted_expired"] = prune_expired_prices(today)
    return totals
