from django.db import migrations


def deactivate_demo_prices(apps, schema_editor):
    MarketPrice = apps.get_model("market_prices", "MarketPrice")
    MarketPrice.objects.filter(source__iexact="mock-development").update(is_active=False)


class Migration(migrations.Migration):
    dependencies = [("market_prices", "0005_marketprice_fqp_marketprice_price_type_and_more")]
    operations = [migrations.RunPython(deactivate_demo_prices, migrations.RunPython.noop)]
