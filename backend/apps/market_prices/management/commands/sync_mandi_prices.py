from django.core.management.base import BaseCommand
from apps.market_prices.services.historical import AMIS_RETENTION_DAYS, sync_recent
from apps.market_prices.services.providers import AMISPriceProvider
from apps.market_prices.services.sync import sync_markets

class Command(BaseCommand):
    help="Refresh and retain the latest 60 days of AMIS Wheat observations."
    def add_arguments(self,parser): parser.add_argument("--days",type=int,default=AMIS_RETENTION_DAYS)
    def handle(self,*args,**options):
        provider=AMISPriceProvider(); markets=sync_markets(provider)
        summary=sync_recent(provider,days=options["days"],stdout=self.stdout)
        self.stdout.write(f"Markets discovered: {markets['discovered']}")
        self.stdout.write(self.style.SUCCESS(str(summary)))
