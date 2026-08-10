from .base import PushNotificationProvider
class FCMProvider(PushNotificationProvider):
    name="fcm"
    def send(self,user,title,body,data): return {"provider":"fcm","delivered":False,"reason":"Firebase credentials/provider are not configured."}
