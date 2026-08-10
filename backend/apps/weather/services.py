class MockWeatherProvider:
    """Development fallback only; values are illustrative and not live observations."""
    def current(self,lat,lon): return {"provider":"mock","is_live":False,"latitude":lat,"longitude":lon,"temperature_c":25,"condition":"Mock clear"}
    def forecast(self,lat,lon): return {"provider":"mock","is_live":False,"latitude":lat,"longitude":lon,"days":[]}
    def alerts(self,lat,lon): return {"provider":"mock","is_live":False,"alerts":[],"note":"Agricultural alert rules are not implemented yet."}
class WeatherService:
    def __init__(self,provider=None): self.provider=provider or MockWeatherProvider()
    def get_current_weather(self,latitude,longitude): return self.provider.current(latitude,longitude)
    def get_forecast(self,latitude,longitude): return self.provider.forecast(latitude,longitude)
    def get_alerts(self,latitude,longitude): return self.provider.alerts(latitude,longitude)
