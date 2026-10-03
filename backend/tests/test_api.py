from datetime import date
from io import BytesIO
from PIL import Image
import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from rest_framework.test import APIClient
from django.core.management import call_command
from apps.accounts.models import User
from apps.farms.models import Farm
from apps.crops.models import Crop
from apps.notifications.models import Notification

pytestmark=pytest.mark.django_db
def user(email="farmer@example.com",role="FARMER"): return User.objects.create_user(email=email,password="strong-pass-123",full_name="Test Farmer",role=role)
def auth(u): c=APIClient(); c.force_authenticate(u); return c
def farm(u,name="Farm"): return Farm.objects.create(owner=u,name=name,area=10,area_unit="ACRE",district="Lahore",province="Punjab")
def crop(f): return Crop.objects.create(farm=f,crop_type="Wheat",sowing_date=date(2026,1,1),status="ACTIVE")
def image_file(name="leaf.png"):
    output=BytesIO(); Image.new("RGB",(20,20),"green").save(output,"PNG"); return SimpleUploadedFile(name,output.getvalue(),content_type="image/png")

def test_me_and_patch():
    c=auth(user())
    assert c.get("/api/accounts/me/").status_code==200
    updated=c.patch("/api/accounts/me/",{"full_name":"Updated"}); assert updated.status_code==200 and updated.data["full_name"]=="Updated"
    assert APIClient().get("/api/accounts/me/").status_code==401

def test_farm_create_lists_own_and_hides_other():
    one,two=user(),user("two@example.com"); c=auth(one); other=farm(two,"Hidden")
    assert c.post("/api/farms/",{"name":"Mine","area":"2","area_unit":"ACRE","district":"Lahore","province":"Punjab","owner":two.id}).status_code==201
    assert len(c.get("/api/farms/").data["results"])==1
    assert c.get(f"/api/farms/{other.public_id}/").status_code==404

def test_crop_ownership_validation():
    one,two=user(),user("two@example.com"); own=farm(one); foreign=farm(two)
    assert auth(one).post("/api/crops/",{"farm":str(own.public_id),"crop_type":"Wheat","sowing_date":"2026-01-01"}).status_code==201
    assert auth(one).post("/api/crops/",{"farm":str(foreign.public_id),"crop_type":"Wheat","sowing_date":"2026-01-01"}).status_code==400

def test_scan_mock_invalid_file_and_cross_owner(tmp_path,settings):
    call_command("seed_initial_data",verbosity=0)
    settings.MEDIA_ROOT=tmp_path; one,two=user(),user("two@example.com"); own_crop=crop(farm(one)); other_crop=crop(farm(two)); c=auth(one)
    result=c.post("/api/disease-detection/analyze/",{"crop":str(own_crop.public_id),"image":image_file(),"capture_source":"CAMERA"},format="multipart")
    assert result.status_code==201 and result.data["accepted"] and result.data["scan"]["predicted_disease"]=="Leaf Rust"
    bad=SimpleUploadedFile("bad.jpg",b"not an image",content_type="image/jpeg"); assert c.post("/api/disease-detection/analyze/",{"crop":str(own_crop.public_id),"image":bad,"capture_source":"CAMERA"},format="multipart").status_code==400
    assert c.post("/api/disease-detection/analyze/",{"crop":str(other_crop.public_id),"image":image_file(),"capture_source":"CAMERA"},format="multipart").status_code==400

def test_scan_without_crop_for_all_farm_states(tmp_path,settings):
    from apps.disease_detection.models import DiseaseScan
    call_command("seed_initial_data",verbosity=0)
    settings.MEDIA_ROOT=tmp_path
    no_farm=user("no-farm@example.com"); farm_only=user("farm-only@example.com"); with_crop=user("with-crop@example.com")
    farm(farm_only); crop(farm(with_crop))
    for farmer in (no_farm,farm_only,with_crop):
        client=auth(farmer)
        result=client.post("/api/disease-detection/analyze/",{"image":image_file(f"{farmer.id}.png"),"capture_source":"GALLERY"},format="multipart")
        assert result.status_code==201 and result.data["accepted"] and result.data["scan"]["crop"] is None
        assert DiseaseScan.objects.get(public_id=result.data["scan"]["public_id"]).farmer==farmer
        assert client.get("/api/disease-detection/history/").data["results"][0]["public_id"]==result.data["scan"]["public_id"]

def test_crop_health_and_heatmap_are_scoped(tmp_path,settings):
    call_command("seed_initial_data",verbosity=0)
    settings.MEDIA_ROOT=tmp_path; one,two=user(),user("two@example.com"); target=crop(farm(one)); foreign=crop(farm(two)); c=auth(one)
    c.post("/api/disease-detection/analyze/",{"crop":str(target.public_id),"image":image_file(),"capture_source":"CAMERA","latitude":"33.61","longitude":"73.04"},format="multipart")
    report=c.post(f"/api/crop-health/{target.public_id}/generate/"); assert report.status_code==201 and report.data["total_observations"]==1
    assert len(c.get(f"/api/crop-health/{target.public_id}/heatmap/").data["points"])==1
    assert c.get(f"/api/crop-health/{foreign.public_id}/heatmap/").status_code==404

def test_notifications_and_dashboard_permissions():
    one,two=user(),user("two@example.com"); Notification.objects.create(user=one,type="SYSTEM",title="Mine",body="x"); Notification.objects.create(user=two,type="SYSTEM",title="Other",body="x")
    assert len(auth(one).get("/api/notifications/").data["results"])==1
    assert auth(one).get("/api/dashboard/overview/").status_code==403
    assert auth(user("admin@example.com","ADMIN")).get("/api/dashboard/overview/").status_code==200
