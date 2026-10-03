from datetime import date, timedelta
from decimal import Decimal
from unittest.mock import Mock

import pytest
import requests
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.market_prices.models import MarketPrice
from apps.market_prices.services.ingestion import ingest
from apps.market_prices.services.providers.amis import AMISPriceProvider
from apps.market_prices.services.sync import sync_amis
from apps.market_prices.services.historical import backfill, sync_missing_last_known, sync_recent

pytestmark = pytest.mark.django_db


def html_row(market="1 Lahore", minimum="3900", maximum="4100", fqp="4050", quantity="100"):
    return f"""
    <html><body><table>
      <tr><th>Market</th><th>Commodity</th><th>Min</th><th>Max</th><th>FQP</th><th>Quantity</th></tr>
      <tr><td>{market}</td><td>Wheat</td><td>{minimum}</td><td>{maximum}</td><td>{fqp}</td><td>{quantity}</td></tr>
    </table></body></html>
    """


def test_parser_selects_fqp_and_ignores_rows_without_prices():
    html = html_row() + html_row("2 Multan", "-", "-", "-", "50")
    records = AMISPriceProvider.parse_prices(html, date(2026, 9, 26))
    assert len(records) == 1
    assert records[0]["latest_price"] == 4050
    assert records[0]["price_type"] == "FQP"
    assert records[0]["quantity"] == 100


@pytest.mark.parametrize(("minimum", "maximum", "fqp", "expected", "price_type"), [
    ("3900", "4100", "-", 4000, "MIN_MAX_MIDPOINT"),
    ("3900", "-", "-", 3900, "MIN"),
    ("-", "4100", "-", 4100, "MAX"),
])
def test_parser_price_fallbacks(minimum, maximum, fqp, expected, price_type):
    record = AMISPriceProvider.parse_prices(
        html_row(minimum=minimum, maximum=maximum, fqp=fqp), date(2026, 9, 26)
    )[0]
    assert record["latest_price"] == expected
    assert record["price_type"] == price_type


def test_parser_tolerates_malformed_optional_values():
    record = AMISPriceProvider.parse_prices(
        html_row(minimum="bad", maximum="4100", fqp="N/A", quantity="unknown"),
        date(2026, 9, 26),
    )[0]
    assert record["latest_price"] == 4100
    assert record["quantity"] is None


def test_http_failure_is_handled_without_deleting_existing_data():
    existing = MarketPrice.objects.create(
        commodity_id=_commodity().id, market_id=_market().id, city="Lahore",
        district="Lahore", province="Punjab", market_name="Lahore",
        average_price=4000, price_date=date(2026, 9, 20), source="AMIS",
    )
    session = Mock()
    session.headers = {}
    session.get.side_effect = requests.Timeout("AMIS unavailable")
    provider = AMISPriceProvider(session=session, lookback_days=0, request_delay=0)
    summary = ingest(provider)
    assert summary["fetched"] == 0
    assert MarketPrice.objects.filter(pk=existing.pk).exists()


def _commodity():
    from apps.market_prices.models import Commodity
    return Commodity.objects.create(name="Wheat", slug="wheat", category="Crop", unit="PKR/100kg")


def _market():
    from apps.market_prices.models import MandiMarket
    return MandiMarket.objects.create(name="Lahore", city="Lahore", district="Lahore", province="Punjab", external_id="AMIS:1")


class StaticAMISProvider:
    def __init__(self, price="4050", price_date="2026-09-25"):
        self.price = price; self.price_date = price_date; self.request_delay = 0

    def fetch_markets(self):
        return [
            {"source_market_id": 1, "name": "Lahore", "normalized_name": "lahore", "source": "AMIS"},
            {"source_market_id": 2, "name": "Bhakkar", "normalized_name": "bhakkar", "source": "AMIS"},
        ]

    def fetch_prices(self):
        return [{
            "commodity_slug": "wheat", "commodity_name": "Wheat", "category": "Crop",
            "unit": "PKR/100kg", "market_external_id": "AMIS:1", "market_name": "Lahore",
            "city": "Lahore", "district": "Lahore", "province": "Punjab",
            "price_date": self.price_date, "source": "AMIS", "source_reference": AMISPriceProvider.base_url,
            "min_price": "3900", "max_price": "4100", "average_price": self.price,
            "fqp": self.price, "quantity": "100", "price_type": "FQP",
        }]

    def fetch_ingestion_prices_for_date(self, day):
        self.price_date = day.isoformat()
        return self.fetch_prices()


def test_ingestion_is_idempotent_and_updates_existing_row():
    first = ingest(StaticAMISProvider())
    second = ingest(StaticAMISProvider("4075"))
    row = MarketPrice.objects.get(source="AMIS")
    assert first["created"] == 1 and second["updated"] == 1
    assert MarketPrice.objects.count() == 1
    assert row.average_price == Decimal("4075.00")
    assert row.fqp == Decimal("4075.00")


def test_api_returns_persisted_amis_fields_and_excludes_demo_prices():
    sync_amis(StaticAMISProvider())
    buyer = User.objects.create_user(email="buyer@example.com", password="pass12345", full_name="Buyer", role="BUYER")
    client = APIClient(); client.force_authenticate(buyer)
    response = client.get("/api/market-prices/current/?commodity=wheat&search=Lahore", HTTP_HOST="localhost")
    assert response.status_code == 200
    result = response.data["results"][0]
    assert result["source"] == "AMIS"
    assert result["market_id"] == 1
    assert result["latest_price"] == "4050.00"
    assert result["price_type"] == "FQP"
    assert result["price_date"] == "2026-09-25"


def test_market_discovery_is_idempotent_and_includes_market_without_price():
    first = sync_amis(StaticAMISProvider())
    second = sync_amis(StaticAMISProvider())
    from apps.market_prices.models import MandiMarket
    assert first["markets"]["discovered"] == 2
    assert second["markets"]["created"] == 0
    assert MandiMarket.objects.filter(source="AMIS").count() == 2


def test_latest_market_api_keeps_history_but_returns_one_card_per_market():
    sync_amis(StaticAMISProvider("4000", "2026-09-23"))
    sync_amis(StaticAMISProvider("4050", "2026-09-25"))
    buyer = User.objects.create_user(email="latest@example.com", password="pass12345", full_name="Buyer", role="BUYER")
    client = APIClient(); client.force_authenticate(buyer)
    response = client.get("/api/market-prices/current/?page_size=100", HTTP_HOST="localhost")
    assert response.status_code == 200 and response.data["count"] == 1
    assert [item["market"] for item in response.data["results"]] == ["Lahore"]
    lahore = response.data["results"][0]
    assert lahore["latest_price"] == "4050.00" and lahore["price_date"] == "2026-09-25"
    assert MarketPrice.objects.filter(market__normalized_name="lahore").count() == 2


def test_latest_market_search_freshness_and_sorting():
    from django.utils import timezone
    provider = StaticAMISProvider("4050", timezone.localdate().isoformat())
    sync_amis(provider)
    buyer = User.objects.create_user(email="filters@example.com", password="pass12345", full_name="Buyer", role="BUYER")
    client = APIClient(); client.force_authenticate(buyer)
    def results(query): return client.get(f"/api/market-prices/current/?page_size=100&{query}", HTTP_HOST="localhost").data["results"]
    assert [item["market"] for item in results("search=HOR")] == ["Lahore"]
    assert [item["market"] for item in results("freshness=today")] == ["Lahore"]
    assert [item["market"] for item in results("freshness=no_data")] == ["Bhakkar"]
    assert [item["market"] for item in results("sort=market_za")] == ["Lahore"]
    assert results("sort=price_low")[-1]["latest_price"] == "4050.00"
    assert results("sort=price_high")[-1]["latest_price"] == "4050.00"


def test_latest_market_api_uses_old_values_for_null_fields_and_supports_as_of_date():
    sync_amis(StaticAMISProvider("4000", "2026-09-23"))
    market_price=MarketPrice.objects.get(price_date=date(2026,9,23))
    market_price.min_price=Decimal("3900"); market_price.save(update_fields=("min_price",))
    sync_amis(StaticAMISProvider("4050", "2026-09-25"))
    newest=MarketPrice.objects.get(price_date=date(2026,9,25))
    newest.min_price=None; newest.save(update_fields=("min_price",))
    buyer=User.objects.create_user(email="asof@example.com",password="pass12345",full_name="Buyer",role="BUYER")
    client=APIClient(); client.force_authenticate(buyer)

    current=client.get("/api/market-prices/current/?page_size=100",HTTP_HOST="localhost").data["results"][0]
    older=client.get("/api/market-prices/current/?page_size=100&date=2026-09-23",HTTP_HOST="localhost").data["results"][0]

    assert current["latest_price"] == "4050.00" and current["min_price"] == "3900.00"
    assert older["latest_price"] == "4000.00" and older["price_date"] == "2026-09-23"


def test_backfill_stores_each_date_and_resumes_checkpoint():
    provider=StaticAMISProvider(); start=date(2026,9,20)
    first=backfill(provider,start,end_date=date(2026,9,22),max_days=2)
    second=backfill(provider,start,end_date=date(2026,9,22),max_days=2)
    assert first["dates_processed"]==2 and second["dates_processed"]==1
    assert list(MarketPrice.objects.order_by("price_date").values_list("price_date",flat=True))==[date(2026,9,20),date(2026,9,21),date(2026,9,22)]
    assert backfill(provider,start,end_date=date(2026,9,22),max_days=2)["dates_processed"]==0


def test_history_api_is_ordered_and_date_filtered():
    provider=StaticAMISProvider(); sync_amis(provider)
    market = __import__('apps.market_prices.models',fromlist=['MandiMarket']).MandiMarket.objects.get(normalized_name="lahore")
    ingest(StaticAMISProvider("3900","2026-09-21")); ingest(StaticAMISProvider("4100","2026-09-26"))
    buyer=User.objects.create_user(email="history@example.com",password="pass12345",full_name="Buyer",role="BUYER")
    client=APIClient(); client.force_authenticate(buyer)
    response=client.get(f"/api/market-prices/market-history/?market_id={market.public_id}&from=2026-09-22&to=2026-09-26",HTTP_HOST="localhost")
    assert response.status_code==200
    assert [row["price_date"] for row in response.data["history"]]==["2026-09-25","2026-09-26"]


def test_daily_sync_recent_window_is_idempotent(monkeypatch):
    from django.utils import timezone
    provider=StaticAMISProvider(); today=timezone.localdate()
    first=sync_recent(provider,days=3); second=sync_recent(provider,days=3)
    assert first["dates_processed"]==3 and second["dates_processed"]==3
    assert MarketPrice.objects.count()==3


def test_daily_sync_removes_amis_prices_older_than_sixty_days():
    from django.utils import timezone
    provider=StaticAMISProvider(); today=timezone.localdate()
    ingest(StaticAMISProvider("3800", (today-timedelta(days=60)).isoformat()))
    ingest(StaticAMISProvider("3900", (today-timedelta(days=59)).isoformat()))

    summary=sync_recent(provider,days=1)

    assert summary["deleted_expired"] == 1
    assert not MarketPrice.objects.filter(price_date=today-timedelta(days=60)).exists()
    assert MarketPrice.objects.filter(price_date=today-timedelta(days=59)).exists()


def test_missing_market_scraper_keeps_one_genuine_old_fallback():
    from django.utils import timezone
    sync_amis(StaticAMISProvider())
    today=timezone.localdate()

    class MissingProvider(StaticAMISProvider):
        def fetch_ingestion_prices_for_date(self, day):
            if day != today-timedelta(days=60): return []
            row=super().fetch_ingestion_prices_for_date(day)[0]
            row.update(market_name="Bhakkar",city="Bhakkar",district="Bhakkar")
            return [row]

    summary=sync_missing_last_known(MissingProvider(),lookback_days=2)
    fallback=MarketPrice.objects.get(market__normalized_name="bhakkar")

    assert summary["markets_found"] == 1
    assert fallback.price_date == today-timedelta(days=60)
    assert fallback.average_price == Decimal("4050.00")


def test_backfill_skips_empty_calendar_day_without_fake_row():
    class GappedProvider(StaticAMISProvider):
        def fetch_ingestion_prices_for_date(self,day):
            return [] if day==date(2026,9,21) else super().fetch_ingestion_prices_for_date(day)
    summary=backfill(GappedProvider(),date(2026,9,20),end_date=date(2026,9,22),max_days=3)
    assert summary["dates_without_data"]==1
    assert list(MarketPrice.objects.order_by("price_date").values_list("price_date",flat=True))==[date(2026,9,20),date(2026,9,22)]
