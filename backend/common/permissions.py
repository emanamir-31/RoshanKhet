from rest_framework.permissions import BasePermission
class IsAdmin(BasePermission):
    def has_permission(self, request, view): return bool(request.user.is_authenticated and request.user.role == "ADMIN")
class IsFarmer(BasePermission):
    def has_permission(self, request, view): return bool(request.user.is_authenticated and request.user.role == "FARMER")
class IsBuyer(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role=="BUYER")
class IsExpert(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role=="EXPERT")
class IsFarmerOrAdmin(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","ADMIN"))
class IsBuyerOrAdmin(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("BUYER","ADMIN"))
class IsMarketplaceParticipant(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","BUYER","ADMIN"))
class IsCommunityMember(BasePermission):
    def has_permission(self,request,view): return bool(request.user.is_authenticated and request.user.role in ("FARMER","BUYER","EXPERT"))
class IsOwner(BasePermission):
    def has_object_permission(self,request,view,obj): return getattr(obj,"owner",None)==request.user
class IsOwnerOrAdmin(BasePermission):
    def has_object_permission(self, request, view, obj):
        owner = getattr(obj, "owner", getattr(obj, "user", None))
        return request.user.role == "ADMIN" or owner == request.user
