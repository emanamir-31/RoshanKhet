from datetime import date
import pytest
from rest_framework.test import APIClient,APIRequestFactory
from apps.accounts.models import User
from apps.farms.models import Farm
from apps.crops.models import Crop
from common.permissions import IsAdmin,IsFarmer,IsBuyer,IsExpert,IsFarmerOrAdmin

pytestmark=pytest.mark.django_db
PASSWORD="Strong-pass-123"
def create_user(email,role="FARMER",**extra): return User.objects.create_user(email=email,password=PASSWORD,full_name=email,role=role,**extra)
def authenticated(user): c=APIClient(); c.force_authenticate(user); return c
def farm(owner,name="Farm"): return Farm.objects.create(owner=owner,name=name,area=5,area_unit="ACRE",city="Lahore",district="Lahore",province="Punjab")
def crop(farm,status="ACTIVE",crop_type="Wheat"): return Crop.objects.create(farm=farm,crop_type=crop_type,sowing_date=date(2026,1,1),status=status)

class TestAccounts:
    def test_farmer_and_buyer_registration_password_hashing_and_protected_roles(self):
        c=APIClient()
        for role in ("FARMER","BUYER"):
            payload={"email":f"{role.lower()}@example.com","password":PASSWORD,"full_name":role,"role":role}
            result=c.post("/api/accounts/register/",payload); assert result.status_code==201; saved=User.objects.get(email=payload["email"]); assert saved.role==role and saved.password!=PASSWORD and saved.check_password(PASSWORD)
        for role in ("ADMIN","EXPERT"):
            result=c.post("/api/accounts/register/",{"email":f"{role.lower()}@example.com","password":PASSWORD,"full_name":role,"role":role}); assert result.status_code==400

    def test_login_invalid_login_refresh_and_logout(self):
        user=create_user("farmer@example.com"); c=APIClient()
        assert c.post("/api/accounts/login/",{"email":user.email,"password":"wrong"}).status_code==400
        login=c.post("/api/accounts/login/",{"email":user.email.upper(),"password":PASSWORD}); assert login.status_code==200
        refreshed=c.post("/api/accounts/token/refresh/",{"refresh":login.data["refresh"]}); assert refreshed.status_code==200 and refreshed.data["access"]
        active_refresh=refreshed.data.get("refresh",login.data["refresh"])
        c.credentials(HTTP_AUTHORIZATION=f"Bearer {login.data['access']}"); assert c.post("/api/accounts/logout/",{"refresh":active_refresh}).status_code==204
        assert APIClient().post("/api/accounts/token/refresh/",{"refresh":active_refresh}).status_code==401

    def test_me_authentication_updates_allowed_fields_and_ignores_protected_fields(self):
        user=create_user("farmer@example.com"); assert APIClient().get("/api/accounts/me/").status_code==401; c=authenticated(user)
        me=c.get("/api/accounts/me/"); assert me.status_code==200 and me.data["public_id"]==str(user.public_id)
        changed=c.patch("/api/accounts/me/",{"full_name":"Updated","city":"Multan","role":"ADMIN","is_active":False}); assert changed.status_code==200
        user.refresh_from_db(); assert user.full_name=="Updated" and user.city=="Multan" and user.role=="FARMER" and user.is_active

    def test_profile_endpoints_are_current_user_scoped_and_activity_is_empty_contract(self):
        one=create_user("one@example.com"); two=create_user("two@example.com"); c=authenticated(one)
        result=c.patch("/api/profiles/me/",{"full_name":"Only One","role":"ADMIN"}); assert result.status_code==200
        one.refresh_from_db(); two.refresh_from_db(); assert one.full_name=="Only One" and two.full_name!="Only One" and one.role=="FARMER"
        assert c.get("/api/profiles/me/activity/").data=={"diagnoses":[],"listings":[],"orders":[],"harvests":[]}

class TestRBAC:
    @pytest.mark.parametrize("role,permission,allowed",[("FARMER",IsFarmer,True),("BUYER",IsBuyer,True),("ADMIN",IsAdmin,True),("EXPERT",IsExpert,True),("BUYER",IsFarmer,False),("EXPERT",IsAdmin,False)])
    def test_reusable_permissions(self,role,permission,allowed):
        request=APIRequestFactory().get("/"); request.user=create_user(f"{role}-{permission.__name__}@example.com",role)
        assert permission().has_permission(request,None) is allowed
    def test_buyer_and_expert_cannot_create_farms(self):
        payload={"name":"No","area":"1","area_unit":"ACRE","district":"Lahore","province":"Punjab"}
        assert authenticated(create_user("buyer@example.com","BUYER")).post("/api/farms/",payload).status_code==403
        assert authenticated(create_user("expert@example.com","EXPERT")).post("/api/farms/",payload).status_code==403

class TestFarms:
    def test_create_auto_owner_list_retrieve_update_and_supplied_owner_cannot_transfer(self):
        one=create_user("one@example.com"); two=create_user("two@example.com"); hidden=farm(two,"Hidden"); c=authenticated(one)
        result=c.post("/api/farms/",{"name":"Mine","area":"2","area_unit":"ACRE","district":"Lahore","province":"Punjab","owner":two.id}); assert result.status_code==201
        mine=Farm.objects.get(public_id=result.data["public_id"]); assert mine.owner==one
        listed=c.get("/api/farms/").data["results"]; assert [x["name"] for x in listed]==["Mine"]
        assert c.get(f"/api/farms/{mine.public_id}/").status_code==200
        assert c.patch(f"/api/farms/{mine.public_id}/",{"name":"Updated","owner":two.id}).status_code==200; mine.refresh_from_db(); assert mine.name=="Updated" and mine.owner==one
        assert c.get(f"/api/farms/{hidden.public_id}/").status_code==404 and c.patch(f"/api/farms/{hidden.public_id}/",{"name":"X"}).status_code==404
        assert c.delete(f"/api/farms/{mine.public_id}/").status_code==204 and not Farm.objects.filter(pk=mine.pk).exists()

    def test_admin_can_inspect_all_but_cannot_create_farmer_farm(self):
        one=create_user("one@example.com"); farm(one); admin=create_user("admin@example.com","ADMIN"); c=authenticated(admin)
        assert len(c.get("/api/farms/").data["results"])==1
        assert c.post("/api/farms/",{"name":"Bad","area":1,"district":"x","province":"x"}).status_code==403

class TestCrops:
    def test_crud_ownership_invalid_status_and_foreign_farm(self):
        one=create_user("one@example.com"); two=create_user("two@example.com"); own_farm=farm(one); other_farm=farm(two); foreign=crop(other_farm); c=authenticated(one)
        payload={"farm":str(own_farm.public_id),"crop_type":"Wheat","sowing_date":"2026-01-01","status":"PLANNED"}; created=c.post("/api/crops/",payload); assert created.status_code==201
        own=Crop.objects.get(public_id=created.data["public_id"]); assert own.farm==own_farm and len(c.get("/api/crops/").data["results"])==1
        assert c.get(f"/api/crops/{own.public_id}/").status_code==200
        assert c.patch(f"/api/crops/{own.public_id}/",{"status":"ACTIVE"}).status_code==200
        assert c.patch(f"/api/crops/{own.public_id}/",{"status":"UNKNOWN"}).status_code==400
        assert c.get(f"/api/crops/{foreign.public_id}/").status_code==404
        payload["farm"]=str(other_farm.public_id); assert c.post("/api/crops/",payload).status_code==400
        assert c.delete(f"/api/crops/{own.public_id}/").status_code==204

    def test_crop_filters_use_public_farm_uuid_type_and_status(self):
        user=create_user("farmer@example.com"); first=farm(user,"One"); second=farm(user,"Two"); crop(first,"ACTIVE","Wheat"); crop(second,"PLANNED","Rice"); c=authenticated(user)
        assert len(c.get(f"/api/crops/?farm={first.public_id}").data["results"])==1
        assert len(c.get("/api/crops/?crop_type=wheat").data["results"])==1
        assert len(c.get("/api/crops/?status=PLANNED").data["results"])==1
