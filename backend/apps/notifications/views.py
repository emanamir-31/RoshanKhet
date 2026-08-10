from rest_framework import generics,response,viewsets
from .models import Notification,NotificationPreference,DeviceToken
from .serializers import NotificationSerializer,PreferenceSerializer,DeviceTokenSerializer
class NotificationViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class=NotificationSerializer; lookup_field="public_id"; queryset=Notification.objects.none()
    def get_queryset(self): return Notification.objects.none() if getattr(self,"swagger_fake_view",False) else Notification.objects.filter(user=self.request.user)
    def partial_update(self,request,public_id=None): item=self.get_object(); serializer=self.get_serializer(item,data=request.data,partial=True); serializer.is_valid(raise_exception=True); serializer.save(); return response.Response(serializer.data)
    def mark_all_read(self,request): count=self.get_queryset().filter(is_read=False).update(is_read=True); return response.Response({"updated":count})
class PreferenceView(generics.RetrieveUpdateAPIView):
    serializer_class=PreferenceSerializer
    def get_object(self): return NotificationPreference.objects.get_or_create(user=self.request.user)[0]
class DeviceCreate(generics.CreateAPIView): serializer_class=DeviceTokenSerializer
class DeviceDeactivate(generics.DestroyAPIView):
    serializer_class=DeviceTokenSerializer; lookup_field="public_id"; queryset=DeviceToken.objects.none()
    def get_queryset(self): return DeviceToken.objects.none() if getattr(self,"swagger_fake_view",False) else DeviceToken.objects.filter(user=self.request.user,is_active=True)
    def perform_destroy(self,item): item.is_active=False; item.save(update_fields=("is_active","updated_at"))
