from django.urls import path
from .views import NotificationViewSet,PreferenceView,DeviceCreate,DeviceDeactivate
urlpatterns=[path("",NotificationViewSet.as_view({"get":"list"})),path("mark-all-read/",NotificationViewSet.as_view({"post":"mark_all_read"})),path("preferences/",PreferenceView.as_view()),path("devices/",DeviceCreate.as_view()),path("devices/<uuid:public_id>/",DeviceDeactivate.as_view()),path("<uuid:public_id>/",NotificationViewSet.as_view({"get":"retrieve","patch":"partial_update"}))]
