from django.core.management.base import BaseCommand

from apps.market_prices.services.historical import sync_missing_last_known
from apps.market_prices.services.providers import AMISPriceProvider


class Command(BaseCommand):
    help = "Scrape backward for the last genuine AMIS Wheat rate of unpriced markets."

    def add_arguments(self, parser):
        parser.add_argument("--lookback-days", type=int, default=1000)

    def handle(self, *args, **options):
        days = max(1, min(options["lookback_days"], 3650))
        summary = sync_missing_last_known(
            AMISPriceProvider(), lookback_days=days, stdout=self.stdout
        )
        self.stdout.write(self.style.SUCCESS(str(summary)))
