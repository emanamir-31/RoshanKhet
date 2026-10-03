from django.db.models import Q
from rest_framework import decorators,generics,response,status,viewsets
from rest_framework.exceptions import PermissionDenied,ValidationError
from rest_framework.filters import OrderingFilter
from common.permissions import IsFarmer
from .models import Listing,ListingImage
from .serializers import ListingSerializer,ListingImageSerializer
from .filters import ListingFilter
class ListingViewSet(viewsets.ModelViewSet):
    serializer_class=ListingSerializer; queryset=Listing.objects.none(); lookup_field="public_id"; filterset_class=ListingFilter; filter_backends=(*viewsets.ModelViewSet.filter_backends,OrderingFilter); ordering_fields=("created_at","price"); ordering=("-created_at",)
    def get_queryset(self):
        qs=Listing.objects.select_related("seller","approved_by").prefetch_related("images")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        if self.request.user.role in ("ADMIN","SUPER_ADMIN") or self.request.user.is_staff: return qs
        if self.action in ("update","partial_update","destroy","deactivate","add_image"): return qs.filter(seller=self.request.user)
        if self.action=="retrieve": return qs.filter(Q(status=Listing.Status.ACTIVE)|Q(seller=self.request.user))
        return qs.filter(status=Listing.Status.ACTIVE)
    def get_permissions(self): return [IsFarmer()] if self.action in ("create","update","partial_update","destroy","deactivate","add_image") else super().get_permissions()
    def perform_create(self,s): s.save(seller=self.request.user,status=Listing.Status.PENDING)
    def perform_destroy(self,item):
        if item.orders.exists(): raise ValidationError({"detail":"A listing with order history cannot be deleted; deactivate it instead."})
        item.delete()
    @decorators.action(detail=True,methods=["post"])
    def deactivate(self,request,public_id=None): item=self.get_object(); item.status=Listing.Status.INACTIVE; item.save(update_fields=("status","updated_at")); return response.Response(self.get_serializer(item).data)
    @decorators.action(detail=True,methods=["post"],url_path="images")
    def add_image(self,request,public_id=None):
        item=self.get_object(); serializer=ListingImageSerializer(data=request.data); serializer.is_valid(raise_exception=True); image=serializer.save(listing=item,sort_order=item.images.count())
        if item.status==Listing.Status.ACTIVE: item.status=Listing.Status.PENDING; item.approved_by=None; item.approved_at=None; item.save(update_fields=("status","approved_by","approved_at","updated_at"))
        return response.Response(ListingImageSerializer(image,context={"request":request}).data,status=status.HTTP_201_CREATED)
class MyListings(generics.ListAPIView):
    serializer_class=ListingSerializer; permission_classes=[IsFarmer]; queryset=Listing.objects.none()
    def get_queryset(self):
        if getattr(self,"swagger_fake_view",False): return Listing.objects.none()
        return Listing.objects.filter(seller=self.request.user).select_related("approved_by").prefetch_related("images")
