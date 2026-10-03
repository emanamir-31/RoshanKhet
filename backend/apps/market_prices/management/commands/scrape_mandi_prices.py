from django.core.management.base import BaseCommand
from django.db.models import Max, Min

from apps.market_prices.models import MarketPrice
from apps.market_prices.services.sync import sync_amis
from apps.market_prices.services.providers import AMISPriceProvider


class Command(BaseCommand):
    help = "Fetch latest available AMIS Wheat prices and upsert them into PostgreSQL."

    def handle(self, *args, **options):
        result = sync_amis(AMISPriceProvider())
        market_summary = result["markets"]
        summary = result["prices"]
        if summary.get("provider_error") or summary["fetched"] == 0:
            self.stdout.write(self.style.WARNING(
                "No valid AMIS prices found. Existing market-price records were retained."
            ))
            return
        self.stdout.write(self.style.SUCCESS("AMIS ingestion complete"))
        self.stdout.write(f"Markets discovered: {market_summary['discovered']}")
        self.stdout.write(f"Markets created: {market_summary['created']}")
        self.stdout.write(f"Markets updated: {market_summary['updated']}")
        self.stdout.write(f"Markets fetched: {summary['fetched']}")
        self.stdout.write(f"Created: {summary['created']}")
        self.stdout.write(f"Updated: {summary['updated']}")
        self.stdout.write(f"Skipped/failed: {summary['skipped'] + summary['failed']}")
        date_range = MarketPrice.objects.filter(source="AMIS", is_active=True).aggregate(
            earliest=Min("price_date"), latest=Max("price_date")
        )
        self.stdout.write(
            f"Source date range: {date_range['earliest']} to {date_range['latest']}"
        )
