from django.contrib import admin
from .models import CommunityPost,PostComment,PostLike
@admin.register(CommunityPost)
class PostAdmin(admin.ModelAdmin): list_display=("title","author","topic","crop_type","is_active","created_at"); search_fields=("title","content","author__email"); list_filter=("topic","crop_type","is_active")
@admin.register(PostComment)
class CommentAdmin(admin.ModelAdmin): list_display=("post","author","is_active","created_at"); search_fields=("content","author__email"); list_filter=("is_active",)
@admin.register(PostLike)
class LikeAdmin(admin.ModelAdmin): list_display=("post","user","created_at"); search_fields=("user__email",)
