import uuid
from django.conf import settings
from django.db import models
class CommunityPost(models.Model):
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); author=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="community_posts"); title=models.CharField(max_length=180,blank=True); content=models.TextField(); image=models.ImageField(upload_to="community/",blank=True); crop_type=models.CharField(max_length=100,blank=True); topic=models.CharField(max_length=100,blank=True); is_active=models.BooleanField(default=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    class Meta: ordering=("-created_at",); indexes=[models.Index(fields=("is_active","topic","created_at"),name="community_post_browse_idx")]
class PostComment(models.Model):
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); post=models.ForeignKey(CommunityPost,on_delete=models.CASCADE,related_name="comments"); author=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="post_comments"); content=models.TextField(); is_active=models.BooleanField(default=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True)
    class Meta: ordering=("created_at",); indexes=[models.Index(fields=("post","is_active","created_at"),name="community_comment_idx")]
class PostLike(models.Model):
    post=models.ForeignKey(CommunityPost,on_delete=models.CASCADE,related_name="likes"); user=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.CASCADE,related_name="post_likes"); created_at=models.DateTimeField(auto_now_add=True)
    class Meta: constraints=[models.UniqueConstraint(fields=("post","user"),name="unique_post_like")]
