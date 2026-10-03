from datetime import date
from decimal import Decimal,InvalidOperation

class NormalizationError(ValueError): pass
def _money(value,required=False):
    if value in (None,""):
        if required: raise NormalizationError("average_price is required")
        return None
    try: result=Decimal(str(value)).quantize(Decimal("0.01"))
    except (InvalidOperation,ValueError): raise NormalizationError("invalid monetary value")
    if result<0: raise NormalizationError("prices cannot be negative")
    return result
def normalize(record):
    required=("commodity_slug","commodity_name","market_external_id","market_name","city","district","province","price_date","source","unit")
    missing=[key for key in required if not record.get(key)]
    if missing: raise NormalizationError(f"missing fields: {', '.join(missing)}")
    try: day=date.fromisoformat(record["price_date"]) if isinstance(record["price_date"],str) else record["price_date"]
    except (TypeError,ValueError): raise NormalizationError("invalid price_date")
    return {**record,"price_date":day,"min_price":_money(record.get("min_price")),"max_price":_money(record.get("max_price")),"average_price":_money(record.get("average_price"),required=True),"fqp":_money(record.get("fqp")),"quantity":_money(record.get("quantity"))}
