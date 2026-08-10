from .base import PushNotificationProvider
class DeterministicMockPushProvider(PushNotificationProvider):
    """Development-only provider; records no external side effects and never contacts FCM."""
    name="mock"
    def send(self,user,title,body,data):
        active=user.push_devices.filter(is_active=True).count()
        return {"provider":"mock","delivered":active>0,"device_count":active,"mock":True}
