from .base import MandiPriceProvider
class DeterministicMockMandiProvider(MandiPriceProvider):
    """Stable demo records; this provider does not contact or represent a government feed."""
    def fetch_prices(self):
        common={"commodity_slug":"wheat","commodity_name":"Wheat","category":"Crop","unit":"PKR/40kg","price_date":"2026-01-15","source":"mock-development"}
        return [
            {**common,"market_external_id":"MOCK-LHR-01","market_name":"Lahore Demo Mandi","city":"Lahore","district":"Lahore","province":"Punjab","min_price":"3900.00","max_price":"4100.00","average_price":"4000.00"},
            {**common,"market_external_id":"MOCK-RWP-01","market_name":"Rawalpindi Demo Mandi","city":"Rawalpindi","district":"Rawalpindi","province":"Punjab","min_price":"4000.00","max_price":"4200.00","average_price":"4100.00"},
            {**common,"market_external_id":"MOCK-MUL-01","market_name":"Multan Demo Mandi","city":"Multan","district":"Multan","province":"Punjab","min_price":"3800.00","max_price":"4000.00","average_price":"3900.00"},
        ]
