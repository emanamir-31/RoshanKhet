from django.core.management.base import BaseCommand
from django.core.management.base import CommandError
from django.conf import settings
from apps.market_prices.services.ingestion import ingest
from apps.market_prices.services.providers import DeterministicMockMandiProvider
class Command(BaseCommand):
    help="Ingest mandi prices through the configured provider (deterministic mock in development)."
    def handle(self,*args,**opts):
        provider_name=settings.MANDI_PROVIDER.lower()
        if provider_name!="mock" and not (provider_name=="unconfigured" and settings.ALLOW_MOCK_PROVIDERS):
            raise CommandError(f"Unsupported or unconfigured mandi provider: {provider_name}")
        summary=ingest(DeterministicMockMandiProvider())
        self.stdout.write(self.style.SUCCESS(" ".join(f"{key.title()}: {value}" for key,value in summary.items())))
