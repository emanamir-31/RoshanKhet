from rest_framework import serializers
from django.db import transaction
from .models import Listing,ListingImage
from .services.image_validation import validate_listing_image
class ListingImageSerializer(serializers.ModelSerializer):
    image=serializers.ImageField(validators=[validate_listing_image])
    class Meta: model=ListingImage; fields=("public_id","image","sort_order","created_at"); read_only_fields=("public_id","created_at")
class ListingSerializer(serializers.ModelSerializer):
    seller=serializers.UUIDField(source="seller.public_id",read_only=True); approved_by=serializers.UUIDField(source="approved_by.public_id",read_only=True,allow_null=True); images=ListingImageSerializer(many=True,read_only=True); uploaded_images=serializers.ListField(child=serializers.ImageField(validators=[validate_listing_image]),write_only=True,required=False,max_length=8)
    class Meta:
        model=Listing; fields=("public_id","seller","title","description","category","crop_type","price","quantity","quantity_unit","city","district","province","status","rejection_reason","approved_by","approved_at","images","uploaded_images","created_at","updated_at"); read_only_fields=("public_id","seller","status","rejection_reason","approved_by","approved_at","created_at","updated_at")
    def validate_price(self,value):
        if value<0: raise serializers.ValidationError("Must be non-negative.")
        return value
    def validate_quantity(self,value):
        if value<=0: raise serializers.ValidationError("Must be greater than zero.")
        return value
    @transaction.atomic
    def create(self,data):
        images=data.pop("uploaded_images",[]); item=super().create(data)
        for index,image in enumerate(images): ListingImage.objects.create(listing=item,image=image,sort_order=index)
        return item
    @transaction.atomic
    def update(self,instance,data):
        images=data.pop("uploaded_images",[]); important={"title","description","category","crop_type","price","quantity"}
        if instance.status==Listing.Status.ACTIVE and (important.intersection(data) or images):
            instance.status=Listing.Status.PENDING; instance.approved_by=None; instance.approved_at=None; instance.rejection_reason=""
        item=super().update(instance,data)
        start=item.images.count()
        for index,image in enumerate(images,start=start): ListingImage.objects.create(listing=item,image=image,sort_order=index)
        return item
