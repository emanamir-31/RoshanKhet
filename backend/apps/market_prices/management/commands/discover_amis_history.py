from django.core.management.base import BaseCommand
from apps.market_prices.services.historical import get_sync_state
from apps.market_prices.services.providers import AMISPriceProvider

class Command(BaseCommand):
    help="Probe AMIS conservatively to discover the earliest confirmed Wheat history boundary."
    def add_arguments(self,parser): parser.add_argument("--max-probes",type=int,default=80)
    def handle(self,*args,**options):
        result=AMISPriceProvider().discover_available_date_range(max_probes=max(7,options["max_probes"]))
        if result["earliest"] and result["confirmed"]:
            state=get_sync_state(); state.oldest_source_date=result["earliest"]; state.save(update_fields=("oldest_source_date","updated_at"))
        self.stdout.write(str(result))
