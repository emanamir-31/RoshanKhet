from django.db.models import Count,Q
from rest_framework import decorators,mixins,response,viewsets,status
from rest_framework.exceptions import PermissionDenied
from rest_framework.filters import SearchFilter
from common.permissions import IsCommunityMember
from .models import CommunityPost,PostLike,PostComment
from .serializers import PostSerializer,CommentSerializer
class PostViewSet(viewsets.ModelViewSet):
    serializer_class=PostSerializer; queryset=CommunityPost.objects.none(); lookup_field="public_id"; filterset_fields=("topic","crop_type"); filter_backends=(*viewsets.ModelViewSet.filter_backends,SearchFilter); search_fields=("title","content")
    def get_queryset(self):
        qs=CommunityPost.objects.select_related("author").annotate(like_count=Count("likes",distinct=True),comment_count=Count("comments",filter=Q(comments__is_active=True),distinct=True)).order_by("-created_at")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        if self.request.user.role=="ADMIN": return qs
        if self.action in ("update","partial_update","destroy"): return qs.filter(author=self.request.user)
        return qs.filter(is_active=True)
    def get_permissions(self): return [IsCommunityMember()] if self.action in ("create","like","comments") else super().get_permissions()
    def perform_create(self,s): s.save(author=self.request.user)
    def perform_update(self,s):
        if s.instance.author!=self.request.user and self.request.user.role!="ADMIN": raise PermissionDenied()
        s.save()
    def perform_destroy(self,instance):
        if instance.author!=self.request.user and self.request.user.role!="ADMIN": raise PermissionDenied()
        instance.is_active=False; instance.save(update_fields=("is_active","updated_at"))
    @decorators.action(detail=True,methods=["post","delete"])
    def like(self,r,public_id=None):
        post=self.get_object()
        if r.method=="POST": _,created=PostLike.objects.get_or_create(post=post,user=r.user); return response.Response({"liked":True},status=201 if created else 200)
        PostLike.objects.filter(post=post,user=r.user).delete(); return response.Response(status=204)
    @decorators.action(detail=True,methods=["get","post"])
    def comments(self,r,public_id=None):
        post=self.get_object()
        if r.method=="GET":
            queryset=post.comments.filter(is_active=True).select_related("author")
            page=self.paginate_queryset(queryset)
            if page is not None: return self.get_paginated_response(CommentSerializer(page,many=True).data)
            return response.Response(CommentSerializer(queryset,many=True).data)
        s=CommentSerializer(data=r.data); s.is_valid(raise_exception=True); s.save(post=post,author=r.user); return response.Response(s.data,status=201)
class CommentViewSet(mixins.ListModelMixin,viewsets.GenericViewSet):
    serializer_class=CommentSerializer; lookup_field="public_id"; queryset=PostComment.objects.none()
    def get_queryset(self):
        qs=PostComment.objects.select_related("author","post")
        if getattr(self,"swagger_fake_view",False): return qs.none()
        return qs if self.request.user.role=="ADMIN" else qs.filter(author=self.request.user,is_active=True)
    def partial_update(self,r,public_id=None): s=self.get_serializer(self.get_object(),data=r.data,partial=True); s.is_valid(raise_exception=True); s.save(); return response.Response(s.data)
    def destroy(self,r,public_id=None): item=self.get_object(); item.is_active=False; item.save(update_fields=("is_active","updated_at")); return response.Response(status=204)
