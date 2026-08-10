from django.core.management.base import BaseCommand
from apps.market_prices.services.ingestion import ingest
from apps.market_prices.services.providers import DeterministicMockMandiProvider
class Command(BaseCommand):
    help="Ingest mandi prices through the configured provider (deterministic mock in development)."
    def handle(self,*args,**opts):
        summary=ingest(DeterministicMockMandiProvider())
        self.stdout.write(self.style.SUCCESS(" ".join(f"{key.title()}: {value}" for key,value in summary.items())))
