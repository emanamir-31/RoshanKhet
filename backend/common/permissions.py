from rest_framework.permissions import BasePermission
class IsAdmin(BasePermission):
    def has_permission(self, request, view):
        return bool(request.user.is_authenticated and (request.user.role in ("ADMIN", "SUPER_ADMIN") or request.user.is_staff or request.user.is_superuser))

class IsSuperAdmin(BasePermission):
    def has_permission(self, request, view):
        return bool(request.user.is_authenticated and (request.user.role == "SUPER_ADMIN" or request.user.is_superuser))
class IsFarmer(BasePermission):
    def has_permission(self, request, view):
        if not request.user.is_authenticated:
            return False
        if str(request.user.role).upper() == "FARMER":
            return True
        self.message = f"Farmer role required. This account has role {request.user.role}."
        return False
class IsBuyer(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role=="BUYER")
class IsExpert(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role=="EXPERT")
class IsFarmerOrAdmin(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","ADMIN","SUPER_ADMIN"))
class IsBuyerOrAdmin(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("BUYER","ADMIN","SUPER_ADMIN"))
class IsMarketplaceParticipant(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","BUYER","ADMIN","SUPER_ADMIN"))
class IsCommunityMember(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","BUYER","EXPERT"))
class IsOwner(BasePermission):
    def has_object_permission(self,request,view,obj): return getattr(obj,"owner",None)==request.user
class IsOwnerOrAdmin(BasePermission):
    def has_object_permission(self, request, view, obj):
        owner = getattr(obj, "owner", getattr(obj, "user", None))
        return request.user.role in ("ADMIN", "SUPER_ADMIN") or owner == request.user
