from django.core.management.base import BaseCommand
from apps.market_prices.services.sync import sync_amis
from apps.market_prices.services.providers import AMISPriceProvider
class Command(BaseCommand):
    help="Backward-compatible alias for scrape_mandi_prices (AMIS Wheat ingestion)."
    def handle(self,*args,**opts):
        summary=sync_amis(AMISPriceProvider())["prices"]
        style=self.style.SUCCESS if summary["fetched"] else self.style.WARNING
        self.stdout.write(style(" ".join(f"{key.title()}: {value}" for key,value in summary.items())))
