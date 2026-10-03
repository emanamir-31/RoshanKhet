from datetime import date
from django.core.management.base import BaseCommand

from apps.market_prices.services.historical import AMIS_RETENTION_DAYS, backfill, retention_cutoff
from apps.market_prices.services.providers import AMISPriceProvider


class Command(BaseCommand):
    help = "Backfill the rolling 60-day AMIS Wheat history window."
    def add_arguments(self, parser):
        parser.add_argument("--start-date")
        parser.add_argument("--max-days", type=int, default=AMIS_RETENTION_DAYS)
    def handle(self, *args, **options):
        start=date.fromisoformat(options["start_date"]) if options["start_date"] else retention_cutoff()
        limit=max(1, min(options["max_days"], AMIS_RETENTION_DAYS))
        summary=backfill(AMISPriceProvider(),start,max_days=limit,stdout=self.stdout)
        self.stdout.write(self.style.SUCCESS(str(summary)))
